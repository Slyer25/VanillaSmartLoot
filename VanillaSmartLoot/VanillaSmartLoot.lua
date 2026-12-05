local settings, panel, refresh, scan, pending
local bulkPending, queue, inflight, session, due, lootOpen
local stats={stacks=0,items=0,copper=0}; local cleanupModes={manual="Manual",new="New loot only",full="Bags full",all="Entire inventory"}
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
 if kind=="Quest" or kind=="Key" or kind=="Container" then return true,"protected type" end
 if kind=="Recipe" and settings.recipes then return true,"protected recipe" end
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
-- Read the actual bag slot: item hyperlinks cannot distinguish bound and unbound copies.
local boundTip
local function readBinding(bag,slot)
 if not boundTip then boundTip=CreateFrame("GameTooltip","VSLBindingScanTooltip",UIParent,"GameTooltipTemplate") end
 boundTip:SetOwner(UIParent,"ANCHOR_NONE")
 boundTip:ClearLines()
 boundTip:SetBagItem(bag,slot)
 local n=boundTip:NumLines()
 if type(n)~="number" or n<1 then return nil end
 local first=getglobal and getglobal("VSLBindingScanTooltipTextLeft1") or (_G and _G.VSLBindingScanTooltipTextLeft1)
 if not first or not first:GetText() or first:GetText()=="" then return nil end
 for i=1,n do
  for _,side in ipairs({"Left","Right"}) do
   local key="VSLBindingScanTooltipText"..side..i
   local fs=getglobal and getglobal(key) or (_G and _G[key])
   local t=fs and fs:GetText()
   if t then
    t=string.gsub(t,"|c%x%x%x%x%x%x%x%x",""); t=string.gsub(t,"|r",""); t=string.gsub(t,"^%s+",""); t=string.gsub(t,"%s+$","")
    if t==(ITEM_SOULBOUND or "Soulbound") or t==(ITEM_BIND_QUEST or "Quest Item") then return true end
   end
  end
 end
 return false
end
local function bagBinding(bag,slot)
 local ok,bound=pcall(readBinding,bag,slot)
 if boundTip then pcall(function() boundTip:Hide() end) end
 if not ok then return nil end
 return bound
end
local candidates={}; local page=1
local function bagCandidate(bag,slot)
 local link=GetContainerItemLink(bag,slot); if not link then return nil end
 local tex,count,locked=GetContainerItemInfo(bag,slot)
 if truth(locked) or not count or count<=0 then return nil end
 local keep,reason,total=decision(link,"value"); if keep or not total then return nil end
 -- Protect bound items in every deletion path, including the final recheck.
 if settings.soulbound and bagBinding(bag,slot)~=false then return nil end
 local id=itemID(link); local actual=value(id,count)
 return {bag=bag,slot=slot,link=link,count=count,total=total,actual=actual,reason=reason}
end
scan=function(chat)
 candidates={}; pending=nil; bulkPending=nil
 for bag=0,4 do for slot=1,GetContainerNumSlots(bag) do local c=bagCandidate(bag,slot); if c then table.insert(candidates,c) end end end
 table.sort(candidates,function(a,b) if a.total==b.total then return a.actual<b.actual end return a.total<b.total end)
 if chat then for _,c in ipairs(candidates) do say(c.link.." x"..c.count.." ["..c.bag..":"..c.slot.."] "..c.reason.."; actual "..money(c.actual)) end say(table.getn(candidates).." candidate(s). No items deleted.") end
 page=1; if refresh then refresh() end
end
local function same(a,b) return a and b and a.bag==b.bag and a.slot==b.slot and a.link==b.link and a.count==b.count and a.total==b.total end
local function cursorClear()
 return CursorHasItem and CursorHasSpell and CursorHasMoney and PickupContainerItem and DeleteCursorItem and not truth(CursorHasItem()) and not truth(CursorHasSpell()) and not truth(CursorHasMoney())
end
local function inventory()
 local counts,free={},0
 for bag=0,4 do for slot=1,GetContainerNumSlots(bag) do
  local link=GetContainerItemLink(bag,slot); local tex,count=GetContainerItemInfo(bag,slot)
  local id=itemID(link)
  if id and count and count>0 then counts[id]=(counts[id] or 0)+count
  elseif not link and not tex then free=free+1 end
 end end
 return counts,free
end
local function inCombat() return UnitAffectingCombat and truth(UnitAffectingCombat("player")) end
local function requestDelete(c,source)
 local current=bagCandidate(c.bag,c.slot)
 if not same(current,c) then say("Inventory or filter changed; deletion cancelled."); return false end
 if not cursorClear() then say("Cursor busy or APIs unavailable; deletion cancelled."); return false end
 if source~="manual" and inCombat() then return false end
 if source~="manual" and ((MerchantFrame and MerchantFrame:IsShown()) or (TradeFrame and TradeFrame:IsShown()) or (BankFrame and BankFrame:IsShown())) then say("Cleanup cancelled while merchant/trade/bank is open."); return false end
 local counts=inventory(); local id=itemID(c.link)
 PickupContainerItem(c.bag,c.slot)
 if not truth(CursorHasItem()) then say("Pickup failed; no deletion requested."); return false end
 DeleteCursorItem()
 inflight={c=c,id=id,before=counts[id] or 0,at=GetTime()+0.5,source=source}
 say("Deletion requested: "..c.link.." x"..c.count.." ("..source..").")
 return true
end
local function deleteCandidate(c)
 if not c or inflight or queue then return end
 if not same(pending,c) then pending=c; bulkPending=nil; if refresh then refresh() end; return end
 pending=nil; requestDelete(c,"manual"); if refresh then refresh() end
end
local function copyCandidates()
 local list={}; for _,c in ipairs(candidates) do table.insert(list,c) end; return list
end
local function startQueue(list,source,expected)
 if queue or inflight or table.getn(list)==0 then return end
 queue={list=list,source=source,index=1,expected=expected}
end
local function deleteAll()
 if queue or inflight then say("Cleanup already running."); return end
 if not bulkPending then
  scan(); if table.getn(candidates)==0 then say("No candidates."); return end
  bulkPending=copyCandidates(); local total=0; for _,c in ipairs(bulkPending) do total=total+c.actual end
  say("Confirm Delete All: "..table.getn(bulkPending).." stack(s), "..money(total).." vendor value. Click again. Permanent."); refresh(); return
 end
 local list=bulkPending; bulkPending=nil; pending=nil; startQueue(list,"bulk"); refresh()
end
local function finishLoot()
 local current=session; session=nil; due=nil
 if not current or settings.cleanup=="manual" or current.mode~=settings.cleanup or inflight or queue then return end
 scan(); local counts,free=inventory(); local list={}
 if settings.cleanup=="full" then
  if free==0 and candidates[1] then list[1]=candidates[1] end
 elseif settings.cleanup=="all" then list=copyCandidates()
 elseif settings.cleanup=="new" then
  -- Conservative: never delete an item ID that existed at loot opening.
  -- Require explicit self-loot chat evidence AND an exact inventory count.
  for _,c in ipairs(candidates) do local id=itemID(c.link)
   if not current.before[id] and current.received[id] and counts[id]==current.received[id] then table.insert(list,c)
   elseif settings.debug then say("New loot skip: "..c.link.." (preexisting or unconfirmed quantity)") end
  end
 end
 if settings.dryrun then
  for _,c in ipairs(list) do say("DRY RUN: would delete "..c.link.." x"..c.count.." ("..money(c.actual)..")") end
  if settings.debug or table.getn(list)>0 then say("Dry run: "..table.getn(list).." candidate stack(s); nothing deleted.") end
 else startQueue(list,settings.cleanup,settings.cleanup=="new" and current.received or nil) end
end
local function lootMessage(msg)
 if not session or not msg or (due and GetTime()>due) then return end
 -- English client, only explicit self loot. Never infer from generic BAG_UPDATE.
 if not string.find(msg,"^You receive loot:") then return end
 local a,b,id=string.find(msg,"item:(%d+)"); id=tonumber(id); if not id then return end
 local _,_,n=string.find(msg,"|h|r%s*x(%d+)"); if not n then local a,b,v=string.find(msg,"|h%s*x(%d+)"); n=v end; n=tonumber(n) or 1
 session.received[id]=(session.received[id] or 0)+n
 if settings.debug then say("Self loot evidence: "..id.." x"..n) end
end
local function cleanupTick()
 if not settings then return end
 local now=GetTime()
 if inflight and now>=inflight.at then
  local t=inflight; inflight=nil; local counts=inventory()
  if cursorClear() and (counts[t.id] or 0)==t.before-t.c.count then
   stats.stacks=stats.stacks+1; stats.items=stats.items+t.c.count; stats.copper=stats.copper+t.c.actual
   say("Deleted: "..t.c.link.." x"..t.c.count)
  else queue=nil; say("Deletion not confirmed; cleanup stopped. Check cursor/client prompt.") end
  scan()
 end
 if not inflight and queue then
  local q=queue; local c=q.list[q.index]
  if not c then queue=nil; if refresh then refresh() end
  elseif (q.source~="bulk" and (settings.cleanup~=q.source or settings.dryrun)) then queue=nil; say("Automatic cleanup cancelled.")
  elseif inCombat() then
   if not q.combatPaused then q.combatPaused=true; say("Cleanup paused in combat; pending stacks retained.") end
  elseif lootOpen or (due and now<due) then
   -- Wait for the next loot window and its bag updates to settle.
  else
   if q.combatPaused then q.combatPaused=nil; say("Combat ended; resuming cleanup.") end
   local id=itemID(c.link); local counts,free=inventory()
   if q.source=="full" and free>0 then queue=nil; say("Bags have free space; cleanup cancelled.")
   elseif q.expected and (counts[id] or 0)~=q.expected[id] then queue=nil; say("New loot quantity changed; cleanup stopped."); scan()
   else
    q.index=q.index+1
    if not requestDelete(c,q.source) then queue=nil; scan()
    elseif q.expected then q.expected[id]=q.expected[id]-c.count end
   end
  end
 end
 if due and now>=due and not inflight and not queue then finishLoot() end
end
local function cancelCleanup()
 queue=nil; session=nil; due=nil; bulkPending=nil; pending=nil
end
local function cycleCleanup()
 cancelCleanup()
 if settings.cleanup=="manual" then settings.cleanup="new" elseif settings.cleanup=="new" then settings.cleanup="full" elseif settings.cleanup=="full" then settings.cleanup="all" else settings.cleanup="manual" end
 -- Every change of automatic mode requires an explicit re-arm.
 settings.dryrun=true; scan()
end
local function status()
 say("Mode: "..settings.mode.."; auto: "..tostring(settings.auto).."; threshold: "..money(settings.threshold).."; valuation: "..settings.valuation)
 say("Cleanup: "..settings.cleanup.."; dry run: "..tostring(settings.dryrun))
 say("Green protection: "..tostring(settings.green).."; Soulbound protection: "..tostring(settings.soulbound).."; Recipe protection: "..tostring(settings.recipes).."; Shift-only: "..tostring(settings.shift).."; Party/raid allowed: "..tostring(settings.allowgroup).."; /vsl opens settings.")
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
  b:SetScript("OnClick",function() settings[key]=truth(b:GetChecked()) and true or false; cancelCleanup(); scan() end); checks[key]=b
 end
 label("VanillaSmartLoot 0.4.3",20,-17,"GameFontNormalLarge"); button("Close",540,-12,70,function() panel:Hide() end)
 label("SELECTIVE LOOT",22,-48); label("Mode",22,-75)
 local mode=button("",86,-69,140,function() if settings.mode=="off" then settings.mode="value" elseif settings.mode=="value" then settings.mode="cloth" else settings.mode="off" end; cancelCleanup(); scan() end)
 check("allowgroup","Allow party / raid",22,-95)
 check("auto","Enable selective autoloot",244,-68); check("shift","Run only on Shift + loot (reversed client)",244,-95)
 check("debug","Debug loot",22,-120)
 button("Loot filtered",244,-120,140,function() loot(true,true) end)
 label("VALUE FILTER / PROTECTIONS",22,-150)
 label("Min stack (silver)",22,-180,"GameFontHighlightSmall")
 local edit=CreateFrame("EditBox","VSLPriceInput",panel,"InputBoxTemplate"); edit:SetWidth(66); edit:SetHeight(22); edit:SetPoint("TOPLEFT",panel,"TOPLEFT",145,-173); edit:SetAutoFocus(false); edit:SetMaxLetters(9)
 local function applyPrice() local n=tonumber(edit:GetText()); if n and n>=0 and n<=1000000 then settings.threshold=math.floor(n*100+0.5); cancelCleanup(); edit:ClearFocus(); scan() else say("Enter a valid silver amount.") end end
 edit:SetScript("OnEnterPressed",applyPrice); edit:SetScript("OnEscapePressed",function() edit:ClearFocus(); refresh() end)
 button("Apply",218,-173,65,applyPrice)
 local val=button("",304,-173,155,function() if settings.valuation=="density" then settings.valuation="yield" elseif settings.valuation=="yield" then settings.valuation="raw" else settings.valuation="density" end; cancelCleanup(); scan() end)
 button("Cloth values",470,-173,135,clothValues)
 check("green","Protect green",22,-203); check("blue","Protect blue",177,-203); check("epic","Protect epic+",332,-203); check("clothkeep","Keep all cloth",477,-203)
 check("soulbound","Protect soulbound",22,-227)
 check("recipes","Protect recipes",192,-227)
 label("Quest, keys, bags always protected.",352,-230,"GameFontHighlightSmall")
 label("Unknown prices / whitelist protected.",352,-242,"GameFontHighlightSmall")
 label("INVENTORY CLEANUP",22,-257)
 local cleanupButton=button("",22,-277,165,cycleCleanup)
 check("dryrun","Auto dry run",196,-277)
 local bulk=button("Delete All",380,-277,110,deleteAll)
 button("Stop",495,-277,110,function() cancelCleanup(); settings.cleanup="manual"; settings.dryrun=true; scan() end)
 button("Scan bags",495,-249,110,function() scan() end)
 label("Item / quantity",24,-310,"GameFontNormalSmall"); label("Max slot",280,-310,"GameFontNormalSmall"); label("Raw now",375,-310,"GameFontNormalSmall")
 local rows={}
 for i=1,5 do
  local y=-329-(i-1)*25; local row={}; local idx=i
  row.name=label("",24,y-5,"GameFontHighlightSmall"); row.name:SetWidth(245); row.name:SetJustifyH("LEFT")
  row.total=label("",280,y-5,"GameFontHighlightSmall"); row.actual=label("",375,y-5,"GameFontHighlightSmall")
  row.del=button("Delete",520,y,85,function() deleteCandidate(candidates[(page-1)*5+idx]) end)
  row.protect=button("Keep",455,y,62,function() local c=candidates[(page-1)*5+idx]; if c then settings.keep[itemID(c.link)]=true; cancelCleanup(); scan() end end)
  local hover=CreateFrame("Button",nil,panel); hover:SetWidth(245); hover:SetHeight(23); hover:SetPoint("TOPLEFT",panel,"TOPLEFT",24,y)
  hover:SetScript("OnEnter",function() local c=candidates[(page-1)*5+idx]; if c then GameTooltip:SetOwner(hover,"ANCHOR_RIGHT"); local _,_,hyper=string.find(c.link,"|H([^|]+)|h"); GameTooltip:SetHyperlink(hyper or c.link); GameTooltip:Show() end end)
  hover:SetScript("OnLeave",function() GameTooltip:Hide() end); row.hover=hover; rows[i]=row
 end
 local info=label("",24,-484,"GameFontHighlightSmall")
 local prev=button("<",460,-478,32,function() if page>1 then page=page-1; pending=nil; refresh() end end)
 local nxt=button(">",570,-478,32,function() if page*5<table.getn(candidates) then page=page+1; pending=nil; refresh() end end)
 local pageText=label("",502,-484,"GameFontHighlightSmall")
 local statText=label("",24,-516,"GameFontHighlightSmall")
 button("Whitelist",495,-507,110,function() say("Whitelist:"); local n=0; for id in pairs(settings.keep) do local name=GetItemInfo(id); say(tostring(id).." - "..(name or "unknown")); n=n+1 end; say(n.." protected ID(s).") end)
 label("Whitelist item ID",24,-554,"GameFontHighlightSmall")
 local white=CreateFrame("EditBox","VSLWhitelistInput",panel,"InputBoxTemplate"); white:SetWidth(90); white:SetHeight(22); white:SetPoint("TOPLEFT",panel,"TOPLEFT",130,-547); white:SetAutoFocus(false); white:SetMaxLetters(12)
 local function changeKeep(keep) local id=tonumber(white:GetText()); if id and id>0 and id==math.floor(id) then if keep then settings.keep[id]=true else settings.keep[id]=nil end; cancelCleanup(); white:ClearFocus(); say((keep and "Protected " or "Unprotected ")..id); scan() else say("Enter a valid item ID.") end end
 button("Protect",230,-547,90,function() changeKeep(true) end); button("Remove",327,-547,90,function() changeKeep(false) end)
 label("/vsl keep <link> also works",432,-554,"GameFontHighlightSmall")
 refresh=function()
  if not settings then return end
  cleanupButton:SetText(cleanupModes[settings.cleanup] or "Manual"); bulk:SetText(bulkPending and "CONFIRM ALL" or "Delete All"); statText:SetText("Session: "..stats.stacks.." stacks / "..stats.items.." items / "..money(stats.copper).." deleted")
  mode:SetText("Mode: "..settings.mode); val:SetText("Cloth: "..settings.valuation); edit:SetText(tostring(settings.threshold/100))
  for key,b in pairs(checks) do if settings[key] then b:SetChecked(1) else b:SetChecked(0) end end
  local n=table.getn(candidates); local max=math.max(1,math.ceil(n/5)); if page>max then page=max end
  for i=1,5 do local row=rows[i]; local c=candidates[(page-1)*5+i]
   if c then local name=GetItemInfo(itemID(c.link)); local _,_,hex=string.find(c.link,"(|c%x%x%x%x%x%x%x%x)"); row.name:SetText((hex or "")..(name or c.link).."|r x"..c.count.." ["..c.bag..":"..c.slot.."]"); row.total:SetText(money(c.total)); row.actual:SetText(money(c.actual)); row.del:SetText(same(pending,c) and "CONFIRM" or "Delete"); row.del:Show(); row.protect:Show(); row.hover:Show()
   else row.name:SetText(""); row.total:SetText(""); row.actual:SetText(""); row.del:Hide(); row.protect:Hide(); row.hover:Hide() end
  end
  info:SetText(bulkPending and "Confirm Delete All; deletion is permanent." or pending and "Confirm selected stack; deletion is permanent." or (n.." candidate stack(s) below threshold")); pageText:SetText(page.." / "..max)
  if page>1 then prev:Enable() else prev:Disable() end; if page<max then nxt:Enable() else nxt:Disable() end
 end
 panel:SetScript("OnHide",function() pending=nil; bulkPending=nil end); panel:Hide()
end
local function showGUI() if not panel then makeGUI() end; if panel:IsShown() then panel:Hide() else scan(); panel:Show() end end
local f=CreateFrame("Frame"); f:RegisterEvent("PLAYER_LOGIN"); f:RegisterEvent("LOOT_OPENED"); f:RegisterEvent("BAG_UPDATE"); f:RegisterEvent("LOOT_SLOT_CLEARED"); f:RegisterEvent("LOOT_CLOSED"); f:RegisterEvent("LOOT_BIND_CONFIRM"); f:RegisterEvent("CHAT_MSG_LOOT")
f:SetScript("OnUpdate",function() cleanupTick() end)
f:SetScript("OnEvent",function()
 if event=="PLAYER_LOGIN" then
  VSLSettings=VSLSettings or {}; settings=VSLSettings; settings.mode=settings.mode or "off"; settings.threshold=settings.threshold or 5000; settings.keep=settings.keep or {}
  if settings.version~="0.3.0" and settings.version~="0.3.1" and settings.version~="0.3.2" and settings.version~="0.4.0" and settings.version~="0.4.1" and settings.version~="0.4.2" and settings.version~="0.4.3" then settings.auto=false; settings.valuation="density"; settings.green=false; settings.blue=true; settings.epic=true; settings.shift=false end
  if settings.version~="0.4.0" and settings.version~="0.4.1" and settings.version~="0.4.2" and settings.version~="0.4.3" then settings.auto=false; settings.mode="off"; settings.cleanup="manual"; settings.dryrun=true end
  settings.version="0.4.3"
  if settings.soulbound==nil then settings.soulbound=true end
  if settings.recipes==nil then settings.recipes=true end
  settings.cleanup=cleanupModes[settings.cleanup] and settings.cleanup or "manual"
  -- Re-arm explicitly after every login/reload to avoid unattended deletion.
  settings.dryrun=true
  if settings.debug==nil then settings.debug=false end
  if settings.allowgroup==nil then settings.allowgroup=false end
  if settings.clothkeep==nil then settings.clothkeep=false end
  say("Loaded. /vsl opens settings.")
 elseif settings and event=="LOOT_OPENED" then
  lootOpen=true
  if queue and queue.source=="bulk" then queue=nil; say("Manual bulk cleanup stopped: new loot opened.") end
  if settings.cleanup~="manual" then
   local counts=inventory(); session={before=counts,received={},mode=settings.cleanup}; due=nil
  end
  if settings.mode~="off" or settings.debug then loot(settings.auto,false) end
 elseif settings and event=="CHAT_MSG_LOOT" then lootMessage(arg1)
 elseif settings and event=="LOOT_CLOSED" then
  lootOpen=false
  if session then due=GetTime()+0.8 end
  if settings.debug then say("Event "..event.."; slot="..tostring(arg1)) end
 elseif settings and settings.debug and (event=="LOOT_SLOT_CLEARED" or event=="LOOT_BIND_CONFIRM") then say("Event "..event.."; slot="..tostring(arg1))
 elseif event=="BAG_UPDATE" and panel and panel:IsShown() then pending=nil; scan() end
end)
SLASH_VANILLASMARTLOOT1="/vsl"
SlashCmdList["VANILLASMARTLOOT"]=function(msg)
 if not settings then return end
 local a,b,cmd,rest=string.find(msg or "","^%s*(%S+)%s*(.-)%s*$"); cmd=cmd and string.lower(cmd) or ""; rest=rest or ""
 if cmd=="" or cmd=="gui" then showGUI(); return
 elseif cmd=="cloth" or cmd=="value" or cmd=="off" then settings.mode=cmd
 elseif (cmd=="auto" or cmd=="clothkeep" or cmd=="green" or cmd=="blue" or cmd=="epic" or cmd=="soulbound" or cmd=="recipes" or cmd=="shift" or cmd=="allowgroup" or cmd=="debug") and (rest=="on" or rest=="off") then settings[cmd]=(rest=="on")
 elseif cmd=="valuation" and (rest=="raw" or rest=="yield" or rest=="density") then settings.valuation=rest
 elseif cmd=="bandages" and (rest=="on" or rest=="off") then settings.valuation=rest=="on" and "density" or "raw"
 elseif cmd=="clothvalues" then clothValues(); return
 elseif cmd=="price" and tonumber(rest) and tonumber(rest)>=0 and tonumber(rest)<=1000000 then settings.threshold=math.floor(tonumber(rest)*100+0.5)
 elseif cmd=="keep" or cmd=="unkeep" then local id=itemID(rest) or tonumber(rest); if id then if cmd=="keep" then settings.keep[id]=true else settings.keep[id]=nil end; say(cmd.." "..id) end
 elseif cmd=="cleanup" and cleanupModes[rest] then cancelCleanup(); settings.cleanup=rest; settings.dryrun=true
 elseif cmd=="dryrun" and (rest=="on" or rest=="off") then cancelCleanup(); settings.dryrun=rest=="on"
 elseif cmd=="stop" then cancelCleanup(); settings.cleanup="manual"; settings.dryrun=true
 elseif cmd=="preview" then scan(true); return
 elseif cmd=="loot" then loot(true,true); return
 elseif cmd=="lootpreview" then loot(false,true); return
 else status(); say("/vsl [gui|off|value|cloth|auto on/off|shift on/off|allowgroup on/off|debug on/off|price N|valuation raw/yield/density|green on/off|soulbound on/off|recipes on/off|preview|loot|lootpreview|cleanup manual/new/full/all|dryrun on/off|stop|keep ID|unkeep ID]"); return end
 cancelCleanup(); if panel and panel:IsShown() then scan() end; status()
end
