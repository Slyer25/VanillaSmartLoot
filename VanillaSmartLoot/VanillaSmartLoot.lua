local settings
local cloth = { [2589]=true, [2592]=true, [4306]=true, [4338]=true, [14047]=true, [14256]=true }
-- item ID, cloth required per bandage; one bandage per craft.
local bandages = {
  [2589]={{1251,1,"Linen Bandage"},{2581,2,"Heavy Linen Bandage"}},
  [2592]={{3530,1,"Wool Bandage"},{3531,2,"Heavy Wool Bandage"}},
  [4306]={{6450,1,"Silk Bandage"},{6451,2,"Heavy Silk Bandage"}},
  [4338]={{8544,1,"Mageweave Bandage"},{8545,2,"Heavy Mageweave Bandage"}},
  [14047]={{14529,1,"Runecloth Bandage"},{14530,2,"Heavy Runecloth Bandage"}}
}
local clothList = {{2589,"Linen Cloth"},{2592,"Wool Cloth"},{4306,"Silk Cloth"},{4338,"Mageweave Cloth"},{14047,"Runecloth"},{14256,"Felcloth"}}
local function say(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffVSL:|r "..msg)
end
local function itemID(link)
  if not link then return nil end
  local a,b,id = string.find(link,"item:(%d+)")
  return tonumber(id)
end
local function money(c)
  return string.format("%dg %02ds %02dc",math.floor(c/10000),math.floor(math.mod(c,10000)/100),math.mod(c,100))
end
local function truth(v) return v and v ~= 0 end
local function value(id, stack)
  local entry = VSLVendorData and VSLVendorData[id]
  if type(entry) ~= "string" then return nil end
  local a,b,p,n = string.find(entry,"^(%d+),(%d+)$")
  p,n = tonumber(p),tonumber(n)
  if not p or p <= 0 or not n or n <= 0 then return nil end
  if type(stack)=="number" and stack>0 then n=stack end
  return p*n,p,n
end
-- Compare equal amounts of input cloth, not equal output stacks.
local function effectiveValue(id, stack)
  local raw,p,n=value(id,stack)
  if not raw then return nil end
  local best,method=raw,"vendor"
  if settings.bandages and bandages[id] then
    for _,recipe in ipairs(bandages[id]) do
      local _,bp=value(recipe[1])
      if bp then
        local crafts=math.floor(n/recipe[2])
        local remainder=n-crafts*recipe[2]
        local converted=crafts*bp+remainder*p
        if converted>best then best=converted; method=recipe[3] end
      end
    end
  end
  return best,method,raw
end
local function clothValues()
  for _,entry in ipairs(clothList) do
    local id,name=entry[1],entry[2]
    local _,_,_,_,_,_,_,stack=GetItemInfo(id)
    local best,method,raw=effectiveValue(id,stack)
    if best then say(name..": "..money(raw).." raw -> "..money(best).." ("..method..")")
    else say(name..": unknown price") end
  end
end
local function decision(link)
  local id=itemID(link)
  if not id then return true,"unknown link" end
  local name,unused,q,ilvl,minlvl,kind,sub,stack=GetItemInfo(id)
  if settings.keep[id] then return true,"whitelist" end
  if cloth[id] and (settings.mode=="cloth" or settings.clothkeep) then return true,"cloth protected" end
  if not name or not q or not kind then return true,"unknown item" end
  if q>=2 then return true,"green+" end
  if kind=="Quest" or kind=="Key" or kind=="Recipe" or kind=="Container" then return true,"protected type" end
  if kind=="Trade Goods" and sub=="Cloth" and (settings.mode=="cloth" or settings.clothkeep) then return true,"cloth protected" end
  if settings.mode=="cloth" then return false,"not cloth or green+" end
  local total,method=effectiveValue(id,stack)
  if not total then return true,"unknown price" end
  local reason="max stack "..money(total).." via "..method
  if total<settings.threshold then return false,reason end
  return true,reason
end
local function loot(apply)
  if not settings or settings.mode=="off" then return end
  if (GetNumPartyMembers and GetNumPartyMembers()>0) or (GetNumRaidMembers and GetNumRaidMembers()>0) then return end
  if IsShiftKeyDown and truth(IsShiftKeyDown()) then return end
  for i=GetNumLootItems(),1,-1 do
    local icon,name,count,q,locked=GetLootSlotInfo(i)
    if not truth(locked) then
      if truth(LootSlotIsCoin(i)) then
        if apply then LootSlot(i) else say("Would loot coins") end
      elseif truth(LootSlotIsItem(i)) then
        local link=GetLootSlotLink(i)
        local keep,reason=decision(link)
        if keep then
          if apply then LootSlot(i) else say("Would loot "..(link or name or "?").." ("..reason..")") end
        else say("Skip "..(link or name or "?").." ("..reason..")") end
      end
    end
  end
end
local function preview()
  local found=0
  local old=settings.mode
  settings.mode="value"
  for bag=0,4 do
    for slot=1,GetContainerNumSlots(bag) do
      local link=GetContainerItemLink(bag,slot)
      if link then
        local keep,reason=decision(link)
        if not keep then
          local tex,count=GetContainerItemInfo(bag,slot)
          say("Candidate ["..bag..":"..slot.."] "..link.." x"..tostring(count or 1).." ("..reason..")")
          found=found+1
        end
      end
    end
  end
  settings.mode=old
  say(found.." candidate(s). No items deleted.")
end
local function status()
  say("Mode: "..settings.mode.."; auto: "..tostring(settings.auto).."; threshold: "..money(settings.threshold))
  if not VSLVendorData or not next(VSLVendorData) then say("Vendor database missing; value mode keeps unknown items.") end
  say("Bandage valuation: "..tostring(settings.bandages).."; always keep cloth: "..tostring(settings.clothkeep))
  say("/vsl cloth | value | off | auto on/off | price 50 | preview | loot")
  say("/vsl bandages on/off | clothkeep on/off | clothvalues | keep <itemID> | unkeep <itemID>")
end
local f=CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("LOOT_OPENED")
f:SetScript("OnEvent",function()
  if event=="PLAYER_LOGIN" then
    VSLSettings=VSLSettings or {}
    settings=VSLSettings
    settings.mode=settings.mode or "off"
    settings.threshold=settings.threshold or 5000
    settings.keep=settings.keep or {}
    if settings.auto==nil then settings.auto=false end
    if settings.bandages==nil then settings.bandages=true end
    if settings.clothkeep==nil then settings.clothkeep=false end
    -- Require a fresh opt-in after upgrading, because cloth filtering changed.
    if settings.version~="0.2.0" then settings.auto=false; settings.version="0.2.0" end
    say("Loaded. /vsl for help.")
  elseif event=="LOOT_OPENED" and settings and settings.mode~="off" then
    loot(settings.auto)
  end
end)
SLASH_VANILLASMARTLOOT1="/vsl"
SlashCmdList["VANILLASMARTLOOT"]=function(msg)
  if not settings then return end
  local a,b,cmd,rest=string.find(msg or "","^%s*(%S+)%s*(.-)%s*$")
  cmd=cmd and string.lower(cmd) or ""
  if cmd=="cloth" or cmd=="value" or cmd=="off" then settings.mode=cmd; status()
  elseif cmd=="auto" and (rest=="on" or rest=="off") then settings.auto=(rest=="on"); status()
  elseif cmd=="bandages" and (rest=="on" or rest=="off") then settings.bandages=(rest=="on"); status()
  elseif cmd=="clothkeep" and (rest=="on" or rest=="off") then settings.clothkeep=(rest=="on"); status()
  elseif cmd=="clothvalues" then clothValues()
  elseif cmd=="price" and tonumber(rest) and tonumber(rest)>=0 then settings.threshold=math.floor(tonumber(rest)*100+0.5); status()
  elseif cmd=="keep" or cmd=="unkeep" then
    local id=itemID(rest) or tonumber(rest)
    if id then if cmd=="keep" then settings.keep[id]=true else settings.keep[id]=nil end; say(cmd.." "..id) else say("Enter an item ID or link.") end
  elseif cmd=="preview" then preview()
  elseif cmd=="loot" then loot(true)
  else status() end
end
