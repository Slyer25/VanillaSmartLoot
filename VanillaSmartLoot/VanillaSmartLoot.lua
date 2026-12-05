local settings, panel, refresh, scan, pending
local clothList={{2589,"Linen Cloth"},{2592,"Wool Cloth"},{4306,"Silk Cloth"},{4338,"Mageweave Cloth"},{14047,"Runecloth"},{14256,"Felcloth"}}
local cloth={}
for _,v in ipairs(clothList) do cloth[v[1]]=true end
local bandages={ [2589]={{1251,1,"Linen Bandage"},{2581,2,"Heavy Linen Bandage"}}, [2592]={{3530,1,"Wool Bandage"},{3531,2,"Heavy Wool Bandage"}}, [4306]={{6450,1,"Silk Bandage"},{6451,2,"Heavy Silk Bandage"}}, [4338]={{8544,1,"Mageweave Bandage"},{8545,2,"Heavy Mageweave Bandage"}}, [14047]={{14529,1,"Runecloth Bandage"},{14530,2,"Heavy Runecloth Bandage"}} }
local function say(s) DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffVSL:|r "..s) end
local function truth(v) return v and v~=0 end
local function itemID(link) if not link then return nil end local a,b,id=string.find(link,"item:(%d+)"); return tonumber(id) end
local function money(c) return string.format("%dg %02ds %02dc",math.floor(c/10000),math.floor(math.mod(c,10000)/100),math.mod(c,100)) end
local function value(id,stack)
 local entry=VSLVendorData and VSLVendorData[id]
 if type(entry)~="string" then return nil end
 local a,b,p,n=string.find(entry,"^(%d+),(%d+)$"); p,n=tonumber(p),tonumber(n)
 if not p or p<=0 or not n or n<=0 then return nil end
 if type(stack)=="number" and stack>0 then n=stack end
 return p*n,p,n
end
local function effective(id,stack)
 local raw,p,n=value(id,stack); if not raw then return nil end
 local best,method=raw,"vendor"
 if settings.valuation~="raw" and bandages[id] then
  for _,r in ipairs(bandages[id]) do
   local total,bp=value(r[1]); if bp then
    local converted=total
    if settings.valuation=="yield" then local crafts=math.floor(n/r[2]); converted=crafts*bp+(n-crafts*r[2])*p end
    if converted>best then best,method=converted,r[3] end
   end
  end
 end
 return best,method,raw
end
local function itemInfo(id)
 local a,b,q,d,e,f,g,h=GetItemInfo(id)
 if type(e)=="string" and type(f)=="string" and type(g)=="number" then return a,q,e,f,g end
 return a,q,f,g,h
end
local function clothValues()
 for _,r in ipairs(clothList) do
  local name,q,kind,sub,stack=itemInfo(r[1]); local best,method,raw=effective(r[1],stack)
  if best then say(r[2]..": "..money(raw).." raw -> "..money(best).." ("..method..")") else say(r[2]..": unknown price") end
 end
end
local function decision(link,mode)
 local id=itemID(link); if not id then return true,"unknown link" end
 local name,q,kind,sub,stack=itemInfo(id)
 if settings.keep[id] or id==6948 then return true,"whitelist / hearthstone" end
 if not name or not q or not kind then return true,"unknown item" end
 if kind=="Quest" or kind=="Key" or kind=="Recipe" or kind=="Container" then return true,"protected type" end
 if mode=="cloth" then
  if cloth[id] or (kind=="Trade Goods" and sub=="Cloth") or q>=2 then return true,"cloth or green+" end
  return false,"not cloth or green+"
 end
 if (q==2 and settings.green) or (q==3 and settings.blue) or (q>=4 and settings.epic) then return true,"protected quality" end
 if settings.clothkeep and (cloth[id] or (kind=="Trade Goods" and sub=="Cloth")) then return true,"protected cloth" end
 local total,method=effective(id,stack)
 if not total then return true,"unknown/zero price" end
 return total>=settings.threshold,"max stack "..money(total).." via "..method,total
end
local function grouped() return (GetNumPartyMembers and GetNumPartyMembers()>0) or (GetNumRaidMembers and GetNumRaidMembers()>0) end
local function loot(apply,manual)
 if not settings then return end
 local verbose=manual or settings.debug
 local function log(s) if verbose then say(s) end end
 local shift=IsShiftKeyDown and truth(IsShiftKeyDown())
 local n=GetNumLootItems() or 0
 local method=GetLootMethod and GetLootMethod() or "unknown"
 log("Loot start: "..(manual and "manual" or "event").."; slots="..n.."; apply="..tostring(apply).."; shift="..tostring(shift).."; group="..tostring(grouped()).."; allow="..tostring(settings.allowgroup).."; method="..tostring(method))
 if settings.mode=="off" then log("Selective loot is off; choose Value or Cloth mode."); return end
 if not settings.allowgroup and grouped() then log("Party/raid loot blocked. Enable Allow party / raid in /vsl."); return end
 if not manual and ((settings.shift and not shift) or (not settings.shift and shift)) then log("Blocked by Shift setting."); return end
 local requested=0
 for i=n,1,-1 do
  local icon,name,count,q,locked=GetLootSlotInfo(i)
  local coin,item=LootSlotIsCoin(i),LootSlotIsItem(i)
  local link=not truth(coin) and GetLootSlotLink(i) or nil
  log("Slot "..i..": "..(name or "<empty>").."; qty="..tostring(count).."; quality="..tostring(q).."; locked="..tostring(locked).."; coin="..tostring(coin).."; item="..tostring(item).."; id="..tostring(itemID(link)))
  if truth(locked) then log("  SKIP: client reports locked")
  elseif truth(coin) then
   log("  KEEP: coins")
   if apply then requested=requested+1; log("  Calling LootSlot("..i..")"); LootSlot(i) else say("Would loot coins") end
  elseif truth(item) then
   local keep,reason=decision(link,settings.mode)
   if keep then
    log("  KEEP: "..reason)
    if apply then requested=requested+1; log("  Calling LootSlot("..i..")"); LootSlot(i) else say("Would loot "..(link or name or "?").." ("..reason..")") end
   else say("Skip "..(link or name or "?").." ("..reason..")") end
  else log("  SKIP: not classified as item or coin") end
 end
 log("Loot end: "..requested.." call(s) requested; not proof of collection.")
end
local candidates={}; local page=1
local function bagCandidate(bag,slot)
 local link=GetContainerItemLink(bag,slot); if not link then return nil end
 local tex,count,locked=GetContainerItemInfo(bag,slot)
 if truth(locked) or not count or count<=0 then return nil end
 local keep,reason,total=decision(link,"value"); if keep or not total then return nil end
 local id=itemID(link); local actual=value(id,count)
 return {bag=bag,slot=slot,link=link,count=count,total=total,actual=actual,reason=reason}
end
scan=function(chat)
 candidates={}; pending=nil
 for bag=0,4 do for slot=1,GetContainerNumSlots(bag) do local c=bagCandidate(bag,slot); if c then table.insert(candidates,c) end end end
 table.sort(candidates,function(a,b) if a.total==b.total then return a.actual<b.actual end return a.total<b.total end)
 if chat then for _,c in ipairs(candidates) do say(c.link.." x"..c.count.." ["..c.bag..":"..c.slot.."] "..c.reason.."; actual "..money(c.actual)) end say(table.getn(candidates).." candidate(s). No items deleted.") end
 page=1; if refresh then refresh() end
end
local function same(a,b) return a and b and a.bag==b.bag and a.slot==b.slot and a.link==b.link and a.count==b.count and a.total==b.total end
local function deleteCandidate(c)
 if not c then return end
 if not same(pending,c) then pending=c; if refresh then refresh() end; return end
 pending=nil
 local current=bagCandidate(c.bag,c.slot)
 if not same(current,c) then say("Inventory or filter changed; deletion cancelled."); scan(); return end
 if not CursorHasItem or not CursorHasSpell or not CursorHasMoney or not PickupContainerItem or not DeleteCursorItem then say("Cursor APIs unavailable; no item deleted."); scan(); return end
 if truth(CursorHasItem()) or truth(CursorHasSpell()) or truth(CursorHasMoney()) then say("Clear cursor first; deletion cancelled."); scan(); return end
 PickupContainerItem(c.bag,c.slot)
 if truth(CursorHasItem()) then
  DeleteCursorItem(); say("Deletion requested: "..c.link.." x"..c.count..". Confirm any client prompt.")
 else say("Pickup failed; no deletion requested.") end
 scan()
end
local function status()
 say("Mode: "..settings.mode.."; auto: "..tostring(settings.auto).."; threshold: "..money(settings.threshold).."; valuation: "..settings.valuation)
 say("Green protection: "..tostring(settings.green).."; Shift-only: "..tostring(settings.shift).."; Party/raid allowed: "..tostring(settings.allowgroup).."; /vsl opens settings.")
end
local function makeGUI()
 panel=CreateFrame("Frame","VSLConfigFrame",UIParent); panel:SetWidth(630); panel:SetHeight(594); panel:SetPoint("CENTER",UIParent,"CENTER",0,0)
 panel:SetFrameStrata("DIALOG"); panel:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tile=true,tileSize=32,edgeSize=32,insets={left=8,right=8,top=8,bottom=8}})
 panel:EnableMouse(true); panel:SetMovable(true); panel:RegisterForDrag("LeftButton"); panel:SetScript("OnDragStart",function() panel:StartMoving() end); panel:SetScript("OnDragStop",function() panel:StopMovingOrSizing() end)
 table.insert(UISpecialFrames,"VSLConfigFrame")
 local function label(s,x,y,font) local l=panel:CreateFontString(nil,"OVERLAY",font or "GameFontNormal"); l:SetPoint("TOPLEFT",panel,"TOPLEFT",x,y); l:SetText(s); return l end
 local buttonID=0
 local function button(s,x,y,w,fn) buttonID=buttonID+1; local b=CreateFrame("Button","VSLButton"..buttonID,panel,"UIPanelButtonTemplate"); b:SetWidth(w); b:SetHeight(23); b:SetPoint("TOPLEFT",panel,"TOPLEFT",x,y); b:SetText(s); b:SetScript("OnClick",fn); return b end
 local checks={}
 local function check(key,s,x,y)
  local b=CreateFrame("CheckButton","VSLCheck"..key,panel,"UICheckButtonTemplate"); b:SetWidth(24); b:SetHeight(24); b:SetPoint("TOPLEFT",panel,"TOPLEFT",x,y); label(s,x+25,y-6,"GameFontHighlightSmall")
  b:SetScript("OnClick",function() settings[key]=truth(b:GetChecked()) and true or false; scan() end); checks[key]=b
 end
 label("VanillaSmartLoot 0.3.2",20,-17,"GameFontNormalLarge"); button("Close",540,-12,70,function() panel:Hide() end)
 label("SELECTIVE LOOT",22,-48); label("Mode",22,-75)
 local mode=button("",86,-69,140,function() if settings.mode=="off" then settings.mode="value" elseif settings.mode=="value" then settings.mode="cloth" else settings.mode="off" end; scan() end)
 check("allowgroup","Allow party / raid",22,-95)
 check("auto","Enable selective autoloot",244,-68); check("shift","Run only on Shift + loot (reversed client)",244,-95)
 check("debug","Debug loot",22,-120)
 button("Loot filtered",244,-120,140,function() loot(true,true) end)
 label("VALUE FILTER / PROTECTIONS",22,-150)
 label("Min stack (silver)",22,-180,"GameFontHighlightSmall")
 local edit=CreateFrame("EditBox","VSLPriceInput",panel,"InputBoxTemplate"); edit:SetWidth(66); edit:SetHeight(22); edit:SetPoint("TOPLEFT",panel,"TOPLEFT",145,-173); edit:SetAutoFocus(false); edit:SetMaxLetters(9)
 local function applyPrice() local n=tonumber(edit:GetText()); if n and n>=0 and n<=1000000 then settings.threshold=math.floor(n*100+0.5); edit:ClearFocus(); scan() else say("Enter a valid silver amount.") end end
 edit:SetScript("OnEnterPressed",applyPrice); edit:SetScript("OnEscapePressed",function() edit:ClearFocus(); refresh() end)
 button("Apply",218,-173,65,applyPrice)
 local val=button("",304,-173,155,function() if settings.valuation=="density" then settings.valuation="yield" elseif settings.valuation=="yield" then settings.valuation="raw" else settings.valuation="density" end; scan() end)
 button("Cloth values",470,-173,135,clothValues)
 check("green","Protect green",22,-203); check("blue","Protect blue",177,-203); check("epic","Protect epic+",332,-203); check("clothkeep","Keep all cloth",477,-203)
 label("Quest, keys, recipes, bags, unknown prices and whitelist always protected.",22,-233,"GameFontHighlightSmall")
 label("INVENTORY CLEANUP (manual, value filter)",22,-257)
 button("Scan bags",495,-249,110,function() scan() end)
 label("Item / quantity",24,-283,"GameFontNormalSmall"); label("Max slot value",320,-283,"GameFontNormalSmall"); label("Raw now",418,-283,"GameFontNormalSmall")
 local rows={}
 for i=1,7 do
  local y=-302-(i-1)*25; local row={}; local idx=i
  row.name=label("",24,y-5,"GameFontHighlightSmall"); row.name:SetWidth(285); row.name:SetJustifyH("LEFT")
  row.total=label("",320,y-5,"GameFontHighlightSmall"); row.actual=label("",418,y-5,"GameFontHighlightSmall")
  row.del=button("Delete",505,y,100,function() deleteCandidate(candidates[(page-1)*7+idx]) end); rows[i]=row
 end
 local info=label("",24,-484,"GameFontHighlightSmall")
 local prev=button("<",460,-478,32,function() if page>1 then page=page-1; pending=nil; refresh() end end)
 local nxt=button(">",570,-478,32,function() if page*7<table.getn(candidates) then page=page+1; pending=nil; refresh() end end)
 local pageText=label("",502,-484,"GameFontHighlightSmall")
 label("Delete requires two clicks on the same row. No automatic deletion.",24,-516,"GameFontHighlightSmall")
 label("Whitelist item ID",24,-554,"GameFontHighlightSmall")
 local white=CreateFrame("EditBox","VSLWhitelistInput",panel,"InputBoxTemplate"); white:SetWidth(90); white:SetHeight(22); white:SetPoint("TOPLEFT",panel,"TOPLEFT",130,-547); white:SetAutoFocus(false); white:SetMaxLetters(12)
 local function changeKeep(keep) local id=tonumber(white:GetText()); if id and id>0 and id==math.floor(id) then if keep then settings.keep[id]=true else settings.keep[id]=nil end; white:ClearFocus(); say((keep and "Protected " or "Unprotected ")..id); scan() else say("Enter a valid item ID.") end end
 button("Protect",230,-547,90,function() changeKeep(true) end); button("Remove",327,-547,90,function() changeKeep(false) end)
 label("/vsl keep <link> also works",432,-554,"GameFontHighlightSmall")
 refresh=function()
  if not settings then return end
  mode:SetText("Mode: "..settings.mode); val:SetText("Cloth: "..settings.valuation); edit:SetText(tostring(settings.threshold/100))
  for key,b in pairs(checks) do if settings[key] then b:SetChecked(1) else b:SetChecked(0) end end
  local n=table.getn(candidates); local max=math.max(1,math.ceil(n/7)); if page>max then page=max end
  for i=1,7 do local row=rows[i]; local c=candidates[(page-1)*7+i]
   if c then local name=GetItemInfo(itemID(c.link)); row.name:SetText((name or c.link).." x"..c.count.." ["..c.bag..":"..c.slot.."]"); row.total:SetText(money(c.total)); row.actual:SetText(money(c.actual)); row.del:SetText(same(pending,c) and "CONFIRM" or "Delete"); row.del:Show()
   else row.name:SetText(""); row.total:SetText(""); row.actual:SetText(""); row.del:Hide() end
  end
  info:SetText(pending and "Confirm selected stack; deletion is permanent." or (n.." candidate stack(s) below threshold")); pageText:SetText(page.." / "..max)
  if page>1 then prev:Enable() else prev:Disable() end; if page<max then nxt:Enable() else nxt:Disable() end
 end
 panel:SetScript("OnHide",function() pending=nil end); panel:Hide()
end
local function showGUI() if not panel then makeGUI() end; if panel:IsShown() then panel:Hide() else scan(); panel:Show() end end
local f=CreateFrame("Frame"); f:RegisterEvent("PLAYER_LOGIN"); f:RegisterEvent("LOOT_OPENED"); f:RegisterEvent("BAG_UPDATE"); f:RegisterEvent("LOOT_SLOT_CLEARED"); f:RegisterEvent("LOOT_CLOSED"); f:RegisterEvent("LOOT_BIND_CONFIRM")
f:SetScript("OnEvent",function()
 if event=="PLAYER_LOGIN" then
  VSLSettings=VSLSettings or {}; settings=VSLSettings; settings.mode=settings.mode or "off"; settings.threshold=settings.threshold or 5000; settings.keep=settings.keep or {}
  if settings.version~="0.3.0" and settings.version~="0.3.1" and settings.version~="0.3.2" then settings.auto=false; settings.valuation="density"; settings.green=false; settings.blue=true; settings.epic=true; settings.shift=false end
  settings.version="0.3.2"
  if settings.debug==nil then settings.debug=false end
  if settings.allowgroup==nil then settings.allowgroup=false end
  if settings.clothkeep==nil then settings.clothkeep=false end
  say("Loaded. /vsl opens settings.")
 elseif event=="LOOT_OPENED" and settings and (settings.mode~="off" or settings.debug) then loot(settings.auto,false)
 elseif settings and settings.debug and (event=="LOOT_SLOT_CLEARED" or event=="LOOT_CLOSED" or event=="LOOT_BIND_CONFIRM") then say("Event "..event.."; slot="..tostring(arg1))
 elseif event=="BAG_UPDATE" and panel and panel:IsShown() then pending=nil; scan() end
end)
SLASH_VANILLASMARTLOOT1="/vsl"
SlashCmdList["VANILLASMARTLOOT"]=function(msg)
 if not settings then return end
 local a,b,cmd,rest=string.find(msg or "","^%s*(%S+)%s*(.-)%s*$"); cmd=cmd and string.lower(cmd) or ""; rest=rest or ""
 if cmd=="" or cmd=="gui" then showGUI(); return
 elseif cmd=="cloth" or cmd=="value" or cmd=="off" then settings.mode=cmd
 elseif (cmd=="auto" or cmd=="clothkeep" or cmd=="green" or cmd=="blue" or cmd=="epic" or cmd=="shift" or cmd=="allowgroup" or cmd=="debug") and (rest=="on" or rest=="off") then settings[cmd]=(rest=="on")
 elseif cmd=="valuation" and (rest=="raw" or rest=="yield" or rest=="density") then settings.valuation=rest
 elseif cmd=="bandages" and (rest=="on" or rest=="off") then settings.valuation=rest=="on" and "density" or "raw"
 elseif cmd=="clothvalues" then clothValues(); return
 elseif cmd=="price" and tonumber(rest) and tonumber(rest)>=0 and tonumber(rest)<=1000000 then settings.threshold=math.floor(tonumber(rest)*100+0.5)
 elseif cmd=="keep" or cmd=="unkeep" then local id=itemID(rest) or tonumber(rest); if id then if cmd=="keep" then settings.keep[id]=true else settings.keep[id]=nil end; say(cmd.." "..id) end
 elseif cmd=="preview" then scan(true); return
 elseif cmd=="loot" then loot(true,true); return
 elseif cmd=="lootpreview" then loot(false,true); return
 else status(); say("/vsl [gui|off|value|cloth|auto on/off|shift on/off|allowgroup on/off|debug on/off|price N|valuation raw/yield/density|green on/off|preview|loot|lootpreview|keep ID|unkeep ID]"); return end
 pending=nil; if panel and panel:IsShown() then scan() end; status()
end
