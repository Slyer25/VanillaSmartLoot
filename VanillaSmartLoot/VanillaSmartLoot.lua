local settings, panel, refresh, scan, pending
local refreshIndicator, minimapButton, createIndicator, guiStatusText
local bulkPending, queue, inflight, session, due, lootOpen
local stats={stacks=0,items=0,copper=0,unknown=0}; local cleanupModes={manual="Manual",new="New loot only",full="Bags full",all="Entire inventory"}
local clothList={{2589,"Linen Cloth"},{2592,"Wool Cloth"},{4306,"Silk Cloth"},{4338,"Mageweave Cloth"},{14047,"Runecloth"},{14256,"Felcloth"}}
local cloth={}
for _,v in ipairs(clothList) do cloth[v[1]]=true end
local bandages={ [2589]={{1251,1,"Linen Bandage"},{2581,2,"Heavy Linen Bandage"}}, [2592]={{3530,1,"Wool Bandage"},{3531,2,"Heavy Wool Bandage"}}, [4306]={{6450,1,"Silk Bandage"},{6451,2,"Heavy Silk Bandage"}}, [4338]={{8544,1,"Mageweave Bandage"},{8545,2,"Heavy Mageweave Bandage"}}, [14047]={{14529,1,"Runecloth Bandage"},{14530,2,"Heavy Runecloth Bandage"}} }
local function say(s) DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffVSL:|r "..s) end
local function truth(v) return v and v~=0 end
local function itemID(link) if not link then return nil end local a,b,id=string.find(link,"item:(%d+)"); return tonumber(id) end
local function money(c) if c==nil then return "N/A" end; return string.format("%dg %02ds %02dc",math.floor(c/10000),math.floor(math.mod(c,10000)/100),math.mod(c,100)) end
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
-- Vanilla 1.12: 6 families, 4 ranks, explicit IDs (locale independent).
local scrollRanks={}
for rank,ids in ipairs({{954,955,1180,1181,3012,3013},{1477,1478,1711,1712,2289,2290},{4419,4421,4422,4424,4425,4426},{10305,10306,10307,10308,10309,10310}}) do
 for _,id in ipairs(ids) do scrollRanks[id]=rank end
end
local scrollLabels={off="Off",max="Rank IV only",all="All ranks"}
local lockboxes={}
for _,id in ipairs({4632,4633,4634,4636,4637,4638,5758,5759,5760,16882,16883,16884,16885,6354,6355,13875,13918}) do lockboxes[id]=true end
-- Vanilla spell reagents, including drops not consistently typed as Reagent.
-- IDs are locale independent; protect all classes.
local spellReagents={
 [17030]=true, [17057]=true, [17058]=true, -- Shaman: Ankh, Shiny Fish Scales, Fish Oil
 [17020]=true, [17031]=true, [17032]=true, -- Mage: Arcane Powder, teleport/portal runes
 [17056]=true, -- Mage/Priest: Light Feather
 [17028]=true, [17029]=true, -- Priest: Holy/Sacred Candle
 [17021]=true, [17026]=true, -- Druid: Wild Berries, Wild Thornroot
 [17034]=true, [17035]=true, [17036]=true, [17037]=true, [17038]=true, -- Rebirth seeds
 [17033]=true, [21177]=true, -- Paladin: Symbol of Divinity/Kings
 [5140]=true, [5530]=true, -- Rogue: Flash/Blinding Powder
 [6265]=true, [5565]=true, [16583]=true, -- Warlock: Soul Shard, Infernal Stone, Demonic Figurine
}
local function decision(link,mode,actualCount)
 local id=itemID(link); if not id then return true,"unknown link" end
 local name,q,kind,sub,stack=itemInfo(id)
 if settings.keep[id] or id==6948 then return true,"whitelist / hearthstone" end
 if not name or not q or not kind then return true,"unknown item" end
 -- Explicit discard overrides generic protections in value/inventory cleanup.
 -- Never override whitelist, Hearthstone, unknown item metadata or container safety.
 if kind=="Container" then return true,"protected container" end
 if mode=="value" and settings.discard and settings.discard[id] then
  local total
  if actualCount then total=value(id,actualCount) else total=effective(id,stack) end
  return false,"blacklist ("..money(total)..")",total,true
 end
 if kind=="Quest" or kind=="Key" then return true,"protected type" end
 if kind=="Recipe" and settings.recipes then return true,"protected recipe" end
 if settings.reagents and (spellReagents[id] or kind=="Reagent" or kind=="Reagents") then return true,"protected spell reagent" end
 local rank=scrollRanks[id]
 if rank and (settings.scrolls=="all" or (settings.scrolls=="max" and rank==4)) then return true,"protected scroll" end
 if settings.lockboxes and lockboxes[id] then return true,"protected lockbox" end
 if mode=="cloth" then
  if cloth[id] or (kind=="Trade Goods" and sub=="Cloth") or q>=2 then return true,"cloth or green+" end
  return false,"not cloth or green+"
 end
 if (q==2 and settings.green) or (q==3 and settings.blue) or (q>=4 and settings.epic) then return true,"protected quality" end
 if settings.clothkeep and (cloth[id] or (kind=="Trade Goods" and sub=="Cloth")) then return true,"protected cloth" end
 local total,method
 if actualCount then total=value(id,actualCount); method="actual vendor" else total,method=effective(id,stack) end
 if not total then return true,"unknown/zero price" end
 local basis=actualCount and "actual stack " or "max stack "
 return total>=settings.threshold,basis..money(total).." via "..method,total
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
local candidates={}; local page=1; local manualActual=false
local function bagCandidate(bag,slot,actualMode)
 local link=GetContainerItemLink(bag,slot); if not link then return nil end
 local tex,count,locked=GetContainerItemInfo(bag,slot)
 if truth(locked) or not count or count<=0 then return nil end
 local keep,reason,total,explicit=decision(link,"value",actualMode and count or nil); if keep or (not total and not explicit) then return nil end
 -- Protect bound items in every deletion path, including the final recheck.
 if not explicit and settings.soulbound and bagBinding(bag,slot)~=false then return nil end
 local id=itemID(link); local actual=value(id,count)
 local _,_,_,_,stack=itemInfo(id); local potential=effective(id,stack)
 return {bag=bag,slot=slot,link=link,count=count,total=total,actual=actual,potential=potential,actualMode=actualMode and true or false,reason=reason,explicit=explicit and true or false}
end
local function collectCandidates(actualMode)
 local list={}
 for bag=0,4 do for slot=1,GetContainerNumSlots(bag) do local c=bagCandidate(bag,slot,actualMode); if c then table.insert(list,c) end end end
 table.sort(list,function(a,b)
  -- Explicit discard candidates first; unknown values are not numeric zero.
  if a.explicit~=b.explicit then return a.explicit end
  if a.total~=b.total then
   if a.total==nil then return false end
   if b.total==nil then return true end
   return a.total<b.total
  end
  if a.actual~=b.actual then
   if a.actual==nil then return false end
   if b.actual==nil then return true end
   return a.actual<b.actual
  end
  if a.bag~=b.bag then return a.bag<b.bag end
  return a.slot<b.slot
 end)
 return list
end
scan=function(chat)
 candidates=collectCandidates(manualActual); pending=nil; bulkPending=nil
 if chat then for _,c in ipairs(candidates) do say(c.link.." x"..c.count.." ["..c.bag..":"..c.slot.."] "..c.reason.."; actual "..money(c.actual)) end say(table.getn(candidates).." candidate(s). No items deleted.") end
 page=1; if refresh then refresh() end
end
local function same(a,b) return a and b and a.bag==b.bag and a.slot==b.slot and a.link==b.link and a.count==b.count and a.total==b.total and a.actual==b.actual and a.explicit==b.explicit and a.actualMode==b.actualMode end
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
 local current=bagCandidate(c.bag,c.slot,c.actualMode)
 if not same(current,c) then say("Inventory or filter changed; deletion cancelled."); return false end
 if not cursorClear() then say("Cursor busy or APIs unavailable; deletion cancelled."); return false end
 if source~="manual" and inCombat() then return false end
 if source~="manual" and ((MerchantFrame and MerchantFrame:IsShown()) or (TradeFrame and TradeFrame:IsShown()) or (BankFrame and BankFrame:IsShown())) then say("Cleanup cancelled while merchant/trade/bank is open."); return false end
 local counts=inventory(); local id=itemID(c.link)
 PickupContainerItem(c.bag,c.slot)
 if not truth(CursorHasItem()) then say("Pickup failed; no deletion requested."); return false end
 DeleteCursorItem()
 inflight={c=c,id=id,before=counts[id] or 0,at=GetTime()+0.5,source=source}
 if settings.cleanupdebug then say("Deletion requested: "..c.link.." x"..c.count.." ("..source..").") end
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
  bulkPending=copyCandidates(); local total,unknown=0,0; for _,c in ipairs(bulkPending) do if c.actual then total=total+c.actual else unknown=unknown+1 end end
  say("Confirm Delete All ("..(manualActual and "actual stack" or "max stack").."): "..table.getn(bulkPending).." stack(s), "..money(total).." known vendor value"..(unknown>0 and ("; "..unknown.." unpriced stack(s)") or "")..". Click again. Permanent."); refresh(); return
 end
 local list=bulkPending; bulkPending=nil; pending=nil; startQueue(list,"bulk"); refresh()
end
local function finishLoot()
 local current=session; session=nil; due=nil
 if not current or settings.cleanup=="manual" or current.mode~=settings.cleanup or inflight or queue then return end
 scan(); local counts,free=inventory(); local list={}
 local automaticCandidates=manualActual and collectCandidates(false) or copyCandidates()
 if settings.cleanup=="full" then
  if free==0 and automaticCandidates[1] then list[1]=automaticCandidates[1] end
 elseif settings.cleanup=="all" then list=automaticCandidates
 elseif settings.cleanup=="new" then
  -- Conservative: never delete an item ID that existed at loot opening.
  -- Require explicit self-loot chat evidence AND an exact inventory count.
  for _,c in ipairs(automaticCandidates) do local id=itemID(c.link)
   if not current.before[id] and current.received[id] and counts[id]==current.received[id] then table.insert(list,c)
   elseif settings.cleanupdebug then say("New loot skip: "..c.link.." (preexisting or unconfirmed quantity)") end
  end
 end
 if settings.dryrun then
  for _,c in ipairs(list) do say("DRY RUN: would delete "..c.link.." x"..c.count.." ("..money(c.actual)..")") end
  if settings.cleanupdebug or table.getn(list)>0 then say("Dry run: "..table.getn(list).." candidate stack(s); nothing deleted.") end
 else startQueue(list,settings.cleanup,settings.cleanup=="new" and current.received or nil) end
end
local function lootMessage(msg)
 if not session or not msg or (due and GetTime()>due) then return end
 -- English client, only explicit self loot. Never infer from generic BAG_UPDATE.
 if not string.find(msg,"^You receive loot:") then return end
 local a,b,id=string.find(msg,"item:(%d+)"); id=tonumber(id); if not id then return end
 local _,_,n=string.find(msg,"|h|r%s*x(%d+)"); if not n then local a,b,v=string.find(msg,"|h%s*x(%d+)"); n=v end; n=tonumber(n) or 1
 session.received[id]=(session.received[id] or 0)+n
 if settings.cleanupdebug then say("Self loot evidence: "..id.." x"..n) end
end
local function cleanupTick()
 if not settings then return end
 local now=GetTime()
 if inflight and now>=inflight.at then
  local t=inflight; inflight=nil; local counts=inventory()
  if cursorClear() and (counts[t.id] or 0)==t.before-t.c.count then
   stats.stacks=stats.stacks+1; stats.items=stats.items+t.c.count; if t.c.actual then stats.copper=stats.copper+t.c.actual else stats.unknown=stats.unknown+1 end
   if settings.notify then say("Deleted: "..t.c.link.." x"..t.c.count) end
  else queue=nil; say("Deletion not confirmed; cleanup stopped. Check cursor/client prompt.") end
  scan()
 end
 if not inflight and queue then
  local q=queue; local c=q.list[q.index]
  if not c then queue=nil; if refresh then refresh() end
  elseif (q.source~="bulk" and (settings.cleanup~=q.source or settings.dryrun)) then queue=nil; say("Automatic cleanup cancelled.")
  elseif inCombat() then
   if not q.combatPaused then q.combatPaused=true; if settings.cleanupdebug then say("Cleanup paused in combat; pending stacks retained.") end end
  elseif lootOpen or (due and now<due) then
   -- Wait for the next loot window and its bag updates to settle.
  else
   if q.combatPaused then q.combatPaused=nil; if settings.cleanupdebug then say("Combat ended; resuming cleanup.") end end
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
 if refreshIndicator then refreshIndicator() end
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
 say("Cleanup: "..settings.cleanup.."; dry run: "..tostring(settings.dryrun).."; scrolls: "..settings.scrolls.."; lockboxes: "..tostring(settings.lockboxes))
 say("Green protection: "..tostring(settings.green).."; Soulbound protection: "..tostring(settings.soulbound).."; Recipe protection: "..tostring(settings.recipes).."; Reagent protection: "..tostring(settings.reagents).."; Shift-only: "..tostring(settings.shift).."; Party/raid allowed: "..tostring(settings.allowgroup).."; /vsl opens settings.")
end
local function cleanupStatus()
 if settings.cleanup=="manual" then return "MANUAL",0.8,0.8,0.8 end
 if settings.dryrun then return "DRY RUN",1,0.8,0.2 end
 if inCombat() then return "PAUSED (combat)",1,0.65,0.2 end
 return "ACTIVE",0.3,1,0.4
end
local function restorePosition(frame,key,defaultX,defaultY)
 local pos=settings[key]
 local x,y=defaultX,defaultY
 if type(pos)=="table" and type(pos.x)=="number" and type(pos.y)=="number" then x,y=pos.x,pos.y end
 frame:ClearAllPoints(); frame:SetPoint("CENTER",UIParent,"CENTER",x,y)
end
local function savePosition(frame,key)
 local x,y=frame:GetCenter(); local px,py=UIParent:GetCenter()
 if type(x)=="number" and type(y)=="number" and type(px)=="number" and type(py)=="number" then settings[key]={x=x-px,y=y-py} end
end
local function makeGUI()
 panel=CreateFrame("Frame","VSLConfigFrame",UIParent); panel:SetWidth(630); panel:SetHeight(415); restorePosition(panel,"panelPosition",0,0); panel:SetClampedToScreen(true)
 panel:SetFrameStrata("DIALOG"); panel:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tile=true,tileSize=32,edgeSize=32,insets={left=8,right=8,top=8,bottom=8}})
 panel:SetBackdropColor(0.06,0.06,0.06,1)
 local shade=panel:CreateTexture(nil,"BACKGROUND"); shade:SetPoint("TOPLEFT",panel,"TOPLEFT",8,-8); shade:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-8,8); shade:SetTexture(0.025,0.025,0.025,0.92)
 panel:EnableMouse(true); panel:SetMovable(true); panel:RegisterForDrag("LeftButton"); panel:SetScript("OnDragStart",function() panel:StartMoving() end); panel:SetScript("OnDragStop",function() panel:StopMovingOrSizing(); savePosition(panel,"panelPosition") end)
 table.insert(UISpecialFrames,"VSLConfigFrame")
 local parent=panel
 local function label(s,x,y,font) local l=parent:CreateFontString(nil,"OVERLAY",font or "GameFontNormal"); l:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y); l:SetText(s); return l end
 local buttonID=0
 local function button(s,x,y,w,fn) buttonID=buttonID+1; local b=CreateFrame("Button","VSLButton"..buttonID,parent,"UIPanelButtonTemplate"); b:SetWidth(w); b:SetHeight(23); b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y); b:SetText(s); b:SetScript("OnClick",fn); return b end
 local checks={}
 local function check(key,s,x,y)
  local b=CreateFrame("CheckButton","VSLCheck"..key,parent,"UICheckButtonTemplate"); b:SetWidth(24); b:SetHeight(24); b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y); label(s,x+25,y-6,"GameFontHighlightSmall")
  b:SetScript("OnClick",function() settings[key]=truth(b:GetChecked()) and true or false; if key~="notify" and key~="debug" and key~="cleanupdebug" and key~="minimap" and key~="indicator" then cancelCleanup(); scan() else refresh() end end); checks[key]=b
 end
 label("VanillaSmartLoot 0.5.4",20,-17,"GameFontNormalLarge"); button("Close",540,-12,70,function() panel:Hide() end)
 local tabs,tabButtons={},{}; local activeTab="Cleanup"; local selectTab
 for i,name in ipairs({"Cleanup","Filters","Lists","Advanced"}) do
  local key=name; tabButtons[key]=button(key,20+(i-1)*150,-42,145,function() selectTab(key) end)
  local tab=CreateFrame("Frame",nil,panel); tab:SetPoint("TOPLEFT",panel,"TOPLEFT",0,-76); tab:SetWidth(630); tab:SetHeight(328); tabs[key]=tab; tab:Hide()
 end
 parent=tabs.Cleanup
 local cleanupButton=button("",22,-8,165,cycleCleanup)
 check("dryrun","Auto dry run",196,-8)
 local statusText=label("",375,-15,"GameFontHighlightSmall"); guiStatusText=statusText
 local bulk=button("Delete All",380,-65,110,deleteAll)
 button("Stop",495,-65,110,function() cancelCleanup(); settings.cleanup="manual"; settings.dryrun=true; scan() end)
 button("Scan bags",22,-65,110,function() scan() end)
 label("Min stack (silver)",22,-40,"GameFontHighlightSmall")
 local edit=CreateFrame("EditBox","VSLPriceInput",parent,"InputBoxTemplate"); edit:SetWidth(66); edit:SetHeight(22); edit:SetPoint("TOPLEFT",parent,"TOPLEFT",145,-33); edit:SetAutoFocus(false); edit:SetMaxLetters(9)
 local editing=false
 local function applyPrice() local n=tonumber(edit:GetText()); if n and n>=0 and n<=1000000 then settings.threshold=math.floor(n*100+0.5); cancelCleanup(); editing=false; edit:ClearFocus(); scan() else say("Enter a valid silver amount.") end end
 edit:SetScript("OnEditFocusGained",function() editing=true end); edit:SetScript("OnEditFocusLost",function() editing=false end)
 edit:SetScript("OnEnterPressed",applyPrice); edit:SetScript("OnEscapePressed",function() editing=false; edit:ClearFocus(); refresh() end)
 button("Apply",218,-33,65,applyPrice)
 local actualCheck=CreateFrame("CheckButton","VSLActualStack",parent,"UICheckButtonTemplate"); actualCheck:SetWidth(24); actualCheck:SetHeight(24); actualCheck:SetPoint("TOPLEFT",parent,"TOPLEFT",310,-32)
 label("Actual stack value (manual only)",335,-39,"GameFontHighlightSmall")
 actualCheck:SetScript("OnClick",function() manualActual=truth(actualCheck:GetChecked()) and true or false; pending=nil; bulkPending=nil; scan() end)
 label("Auto cleanup always uses max slot value.",24,-95,"GameFontHighlightSmall")
 label("Item / quantity",24,-115,"GameFontNormalSmall"); label("Max slot",280,-115,"GameFontNormalSmall"); label("Raw now",375,-115,"GameFontNormalSmall")
 local rows={}
 for i=1,5 do
  local y=-134-(i-1)*25; local row={}; local idx=i
  row.name=label("",24,y-5,"GameFontHighlightSmall"); row.name:SetWidth(245); row.name:SetJustifyH("LEFT")
  row.total=label("",280,y-5,"GameFontHighlightSmall"); row.actual=label("",375,y-5,"GameFontHighlightSmall")
  row.del=button("Delete",520,y,85,function() deleteCandidate(candidates[(page-1)*5+idx]) end)
  row.protect=button("Keep",455,y,62,function() local c=candidates[(page-1)*5+idx]; if c then settings.keep[itemID(c.link)]=true; cancelCleanup(); scan() end end)
  local hover=CreateFrame("Button",nil,parent); hover:SetWidth(245); hover:SetHeight(23); hover:SetPoint("TOPLEFT",parent,"TOPLEFT",24,y)
  hover:SetScript("OnEnter",function() local c=candidates[(page-1)*5+idx]; if c then GameTooltip:SetOwner(hover,"ANCHOR_RIGHT"); local _,_,hyper=string.find(c.link,"|H([^|]+)|h"); GameTooltip:SetHyperlink(hyper or c.link); GameTooltip:Show() end end)
  hover:SetScript("OnLeave",function() GameTooltip:Hide() end); row.hover=hover; rows[i]=row
 end

 local info=label("",24,-270,"GameFontHighlightSmall")
 local prev=button("<",460,-264,32,function() if page>1 then page=page-1; pending=nil; refresh() end end)
 local nxt=button(">",570,-264,32,function() if page*5<table.getn(candidates) then page=page+1; pending=nil; refresh() end end)
 local pageText=label("",502,-270,"GameFontHighlightSmall")
 local statText=label("",24,-302,"GameFontHighlightSmall")
 parent=tabs.Filters
 label("VALUE FILTER / PROTECTIONS",22,-12)
 local val=button("",22,-40,155,function() if settings.valuation=="density" then settings.valuation="yield" elseif settings.valuation=="yield" then settings.valuation="raw" else settings.valuation="density" end; cancelCleanup(); scan() end)
 button("Cloth values",187,-40,135,clothValues)
 check("green","Protect green",22,-82); check("blue","Protect blue",220,-82); check("epic","Protect epic+",420,-82)
 check("clothkeep","Keep all cloth",22,-112); check("soulbound","Protect soulbound",220,-112); check("recipes","Protect recipes",420,-112)
 label("CONSUMABLES / SPECIAL ITEMS",22,-150)
 local scrollButton=button("",22,-177,200,function()
  if settings.scrolls=="max" then settings.scrolls="all" elseif settings.scrolls=="all" then settings.scrolls="off" else settings.scrolls="max" end
  cancelCleanup(); scan()
 end)
 check("lockboxes","Protect lockboxes",240,-177)
  check("reagents","Protect spell reagents",420,-177)
 label("Bags, Hearthstone, whitelist and unreadable item metadata are protected.",24,-222,"GameFontHighlightSmall")
 label("Blacklist overrides other filters, including reagents, quests and keys.",24,-240,"GameFontHighlightSmall")
 label("Density: best full stack of cloth or resulting bandages.",24,-270,"GameFontHighlightSmall")
 label("Yield: best revenue from one stack of cloth. Raw: vendor price only.",24,-288,"GameFontHighlightSmall")
 parent=tabs.Lists
 local listMode="keep"; local listPage=1; local listEntries={}; local listRows={}; local listRefresh
 local function chooseList(key) listMode=key; listPage=1; listRefresh() end
 local keepTab=button("Always keep",22,-8,145,function() chooseList("keep") end)
 local discardTab=button("Always discard",175,-8,145,function() chooseList("discard") end)
 label("Item ID or link",24,-48,"GameFontHighlightSmall")
 local input=CreateFrame("EditBox","VSLWhitelistInput",parent,"InputBoxTemplate"); input:SetWidth(260); input:SetHeight(22); input:SetPoint("TOPLEFT",parent,"TOPLEFT",130,-42); input:SetAutoFocus(false); input:SetMaxLetters(255)
 local function addList()
  local text=input:GetText(); local id=itemID(text) or tonumber(text)
  if not id or id<=0 or id~=math.floor(id) then say("Enter a valid item ID or link."); return end
  local list=listMode=="keep" and settings.keep or settings.discard
  list[id]=true; if listMode=="discard" then say("WARNING: Always discard overrides generic protections, including Soulbound and quest/key items.") end; cancelCleanup(); input:SetText(""); input:ClearFocus(); scan()
 end
 button("Add",400,-42,85,addList); input:SetScript("OnEnterPressed",addList); input:SetScript("OnEscapePressed",function() input:ClearFocus() end)
 label("Item / cached name",24,-82,"GameFontNormalSmall"); label("ID",360,-82,"GameFontNormalSmall")
 for i=1,6 do
  local idx=i; local y=-99-(i-1)*25; local r={}
  r.name=label("",24,y-5,"GameFontHighlightSmall"); r.name:SetWidth(320); r.name:SetJustifyH("LEFT")
  r.id=label("",360,y-5,"GameFontHighlightSmall")
  r.remove=button("Remove",500,y,105,function() local id=listEntries[(listPage-1)*6+idx]; if id then local list=listMode=="keep" and settings.keep or settings.discard; list[id]=nil; cancelCleanup(); scan() end end)
  listRows[i]=r
 end
 local listInfo=label("",24,-265,"GameFontHighlightSmall")
 local listPrev=button("<",460,-259,32,function() if listPage>1 then listPage=listPage-1; listRefresh() end end)
 local listNext=button(">",570,-259,32,function() if listPage*6<table.getn(listEntries) then listPage=listPage+1; listRefresh() end end)
 local listPageText=label("",500,-265,"GameFontHighlightSmall")
 label("WARNING: Always discard overrides filters and unknown prices; whitelist/bags/Hearthstone win.",24,-299,"GameFontHighlightSmall")
 listRefresh=function()
  listEntries={}; local list=listMode=="keep" and settings.keep or settings.discard
  for id,enabled in pairs(list) do if enabled then table.insert(listEntries,id) end end; table.sort(listEntries)
  local n=table.getn(listEntries); local max=math.max(1,math.ceil(n/6)); if listPage>max then listPage=max end
  for i=1,6 do local r=listRows[i]; local id=listEntries[(listPage-1)*6+i]
   if id then local name=GetItemInfo(id); r.name:SetText((name or "Unknown / uncached item")..(listMode=="discard" and settings.keep[id] and " (whitelisted)" or "")); r.id:SetText(tostring(id)); r.remove:Show()
   else r.name:SetText(""); r.id:SetText(""); r.remove:Hide() end
  end
  if listMode=="keep" then keepTab:Disable(); discardTab:Enable() else keepTab:Enable(); discardTab:Disable() end
  listInfo:SetText(n.." item ID(s)"); listPageText:SetText(listPage.." / "..max)
  if listPage>1 then listPrev:Enable() else listPrev:Disable() end; if listPage<max then listNext:Enable() else listNext:Disable() end
 end
 parent=tabs.Advanced
 label("EXPERIMENTAL SELECTIVE LOOT",22,-12)
 local mode=button("",22,-40,140,function() if settings.mode=="off" then settings.mode="value" elseif settings.mode=="value" then settings.mode="cloth" else settings.mode="off" end; cancelCleanup(); scan() end)
 check("auto","Enable selective autoloot",190,-40); check("allowgroup","Allow party / raid",22,-70); check("shift","Run only on Shift + loot",190,-70)
 button("Loot filtered",460,-40,145,function() loot(true,true) end)
 label("Not working on Microbot in previous tests. Use native autoloot + Cleanup.",24,-108,"GameFontHighlightSmall")
 label("NOTIFICATIONS / DISPLAY",22,-148)
 check("notify","Notify deletions",22,-175); check("debug","Debug loot",220,-175); check("cleanupdebug","Debug cleanup",420,-175)
 check("minimap","Show minimap button",22,-205); check("indicator","Show status indicator",220,-205)
 label("Dry run is re-enabled on login/reload and when changing cleanup mode.",24,-254,"GameFontHighlightSmall")
 refresh=function()
  if not settings then return end
  cleanupButton:SetText(cleanupModes[settings.cleanup] or "Manual"); bulk:SetText(bulkPending and "CONFIRM ALL" or "Delete All"); statText:SetText("Session: "..stats.stacks.." stacks / "..stats.items.." items / "..money(stats.copper).." deleted"..(stats.unknown>0 and (" + "..stats.unknown.." unpriced stack(s)") or ""))
  local st,r,g,b=cleanupStatus(); statusText:SetText(st); statusText:SetTextColor(r,g,b)
  mode:SetText("Mode: "..settings.mode); val:SetText("Cloth: "..settings.valuation); scrollButton:SetText("Scrolls: "..(scrollLabels[settings.scrolls] or "Rank IV only")); if not editing then edit:SetText(tostring(settings.threshold/100)) end
  actualCheck:SetChecked(manualActual and 1 or 0)
  for key,b in pairs(checks) do if settings[key] then b:SetChecked(1) else b:SetChecked(0) end end
  local n=table.getn(candidates); local max=math.max(1,math.ceil(n/5)); if page>max then page=max end
  for i=1,5 do local row=rows[i]; local c=candidates[(page-1)*5+i]
   if c then local name=GetItemInfo(itemID(c.link)); local _,_,hex=string.find(c.link,"(|c%x%x%x%x%x%x%x%x)"); row.name:SetText((settings.discard[itemID(c.link)] and "[D] " or "")..(hex or "")..(name or c.link).."|r x"..c.count.." ["..c.bag..":"..c.slot.."]"); row.total:SetText(money(c.potential)); row.actual:SetText(money(c.actual)); row.del:SetText(same(pending,c) and "CONFIRM" or "Delete"); row.del:Show(); row.protect:Show(); row.hover:Show()
   else row.name:SetText(""); row.total:SetText(""); row.actual:SetText(""); row.del:Hide(); row.protect:Hide(); row.hover:Hide() end
  end
  info:SetText(bulkPending and ("Confirm Delete All ("..(manualActual and "actual" or "max").."); permanent.") or pending and "Confirm selected stack; deletion is permanent." or (n.." candidates - "..(manualActual and "actual value" or "max value").." / blacklist")); pageText:SetText(page.." / "..max)
  if page>1 then prev:Enable() else prev:Disable() end; if page<max then nxt:Enable() else nxt:Disable() end
  listRefresh(); if refreshIndicator then refreshIndicator() end
 end
 selectTab=function(key)
  activeTab=key; pending=nil; bulkPending=nil; editing=false; edit:ClearFocus(); input:ClearFocus()
  for name,tab in pairs(tabs) do if name==activeTab then tab:Show(); tabButtons[name]:Disable() else tab:Hide(); tabButtons[name]:Enable() end end
  refresh()
 end
 panel:SetScript("OnHide",function() pending=nil; bulkPending=nil; editing=false; edit:ClearFocus(); input:ClearFocus() end)
 selectTab("Cleanup"); panel:Hide()
end
local function showGUI() if not panel then makeGUI() end; if panel:IsShown() then panel:Hide() else scan(); panel:Show() end end
createIndicator=function()
 if minimapButton then refreshIndicator(); return end
 local host=Minimap or UIParent
 minimapButton=CreateFrame("Button","VSLMinimapButton",host); minimapButton:SetWidth(32); minimapButton:SetHeight(32); minimapButton:SetPoint("TOPLEFT",host,"TOPLEFT",-5,5); minimapButton:SetFrameStrata("MEDIUM")
 minimapButton:SetNormalTexture("Interface\\Icons\\INV_Misc_Coin_01"); minimapButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
 minimapButton:SetScript("OnClick",showGUI)
 minimapButton:SetScript("OnEnter",function() GameTooltip:SetOwner(minimapButton,"ANCHOR_LEFT"); GameTooltip:SetText("VanillaSmartLoot"); local st=cleanupStatus(); GameTooltip:AddLine(st.." - "..(cleanupModes[settings.cleanup] or "Manual")); GameTooltip:AddLine("Threshold: "..money(settings.threshold)); GameTooltip:AddLine("Click to open settings"); GameTooltip:Show() end)
 minimapButton:SetScript("OnLeave",function() GameTooltip:Hide() end)
 local indicator=CreateFrame("Frame","VSLStatusIndicator",UIParent); indicator:SetWidth(60); indicator:SetHeight(14); restorePosition(indicator,"indicatorPosition",0,180); indicator:SetFrameStrata("MEDIUM")
 indicator:SetClampedToScreen(true); indicator:EnableMouse(true); indicator:SetMovable(true); indicator:RegisterForDrag("LeftButton")
 indicator:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=true,tileSize=16,edgeSize=6,insets={left=2,right=2,top=2,bottom=2}}); indicator:SetBackdropColor(0,0,0,0.9)
 indicator:SetScript("OnDragStart",function() indicator:StartMoving() end)
 indicator:SetScript("OnDragStop",function() indicator:StopMovingOrSizing(); savePosition(indicator,"indicatorPosition") end)
 local label=indicator:CreateFontString("VSLStatusIndicatorText","OVERLAY","GameFontNormalSmall"); label:SetPoint("CENTER",indicator,"CENTER",0,0)
 local font,size,flags=label:GetFont(); if font then label:SetFont(font,9,flags) end
 local shortStatus={MANUAL="MAN",["DRY RUN"]="DRY",["PAUSED (combat)"]="PAUSE",ACTIVE="AUTO"}
 local hovered=false
 local function indicatorTooltip()
  GameTooltip:SetOwner(indicator,"ANCHOR_BOTTOM"); GameTooltip:SetText("VanillaSmartLoot")
  local st,r,g,b=cleanupStatus(); GameTooltip:AddLine("Status: "..st,r,g,b)
  GameTooltip:AddLine("Cleanup: "..(cleanupModes[settings.cleanup] or "Manual"))
  GameTooltip:AddLine("Auto dry run: "..(settings.dryrun and "On" or "Off"))
  GameTooltip:AddLine("Threshold: "..money(settings.threshold))
  GameTooltip:AddLine("Loot filter: "..settings.mode.." / Cloth: "..settings.valuation)
  GameTooltip:AddLine("Drag with left mouse button to move"); GameTooltip:Show()
 end
 local function hideIndicatorTooltip() if hovered then hovered=false; GameTooltip:Hide() end end
 indicator:SetScript("OnEnter",function() hovered=true; indicatorTooltip() end)
 indicator:SetScript("OnLeave",hideIndicatorTooltip); indicator:SetScript("OnHide",hideIndicatorTooltip)
 local last
 refreshIndicator=function()
  local st,r,g,b=cleanupStatus(); local text="VSL: "..(shortStatus[st] or st)
  local key=text..":"..tostring(settings.minimap)..":"..tostring(settings.indicator)..":"..settings.cleanup..":"..tostring(settings.dryrun)..":"..tostring(settings.threshold)..":"..settings.mode..":"..settings.valuation
  if last==key then return end; last=key
  label:SetText(text); label:SetTextColor(r,g,b); indicator:SetWidth(math.max(40,math.ceil(label:GetStringWidth() or 0)+10))
  if settings.minimap then minimapButton:Show() else minimapButton:Hide() end
  if settings.indicator then indicator:Show() else indicator:Hide() end
  if hovered then indicatorTooltip() end
  if guiStatusText then guiStatusText:SetText(st); guiStatusText:SetTextColor(r,g,b) end
 end
 refreshIndicator()
end
local f=CreateFrame("Frame"); f:RegisterEvent("PLAYER_LOGIN"); f:RegisterEvent("LOOT_OPENED"); f:RegisterEvent("BAG_UPDATE"); f:RegisterEvent("LOOT_SLOT_CLEARED"); f:RegisterEvent("LOOT_CLOSED"); f:RegisterEvent("LOOT_BIND_CONFIRM"); f:RegisterEvent("CHAT_MSG_LOOT")
f:SetScript("OnUpdate",function() cleanupTick() end)
f:SetScript("OnEvent",function()
 if event=="PLAYER_LOGIN" then
  VSLSettings=VSLSettings or {}; settings=VSLSettings; settings.mode=settings.mode or "off"; settings.threshold=settings.threshold or 5000; settings.keep=settings.keep or {}
  if settings.version~="0.3.0" and settings.version~="0.3.1" and settings.version~="0.3.2" and settings.version~="0.4.0" and settings.version~="0.4.1" and settings.version~="0.4.2" and settings.version~="0.4.3" and settings.version~="0.5.0" and settings.version~="0.5.1" and settings.version~="0.5.2" and settings.version~="0.5.3" and settings.version~="0.5.4" then settings.auto=false; settings.valuation="density"; settings.green=false; settings.blue=true; settings.epic=true; settings.shift=false end
  if settings.version~="0.4.0" and settings.version~="0.4.1" and settings.version~="0.4.2" and settings.version~="0.4.3" and settings.version~="0.5.0" and settings.version~="0.5.1" and settings.version~="0.5.2" and settings.version~="0.5.3" and settings.version~="0.5.4" then settings.auto=false; settings.mode="off"; settings.cleanup="manual"; settings.dryrun=true end
  local priorVersion=settings.version; settings.version="0.5.4"
  if not scrollLabels[settings.scrolls] then settings.scrolls="max" end
  if settings.lockboxes==nil then settings.lockboxes=false end
  manualActual=false
  settings.discard=settings.discard or {}
  if priorVersion~="0.5.3" and priorVersion~="0.5.4" and next(settings.discard) then say("WARNING: Always discard now overrides generic protections. Review your blacklist before arming auto cleanup.") end
  if settings.cleanupdebug==nil then settings.cleanupdebug=settings.debug and true or false end
  if settings.notify==nil then settings.notify=true end
  if settings.minimap==nil then settings.minimap=true end
  if settings.indicator==nil then settings.indicator=true end
  if settings.soulbound==nil then settings.soulbound=true end
  if settings.recipes==nil then settings.recipes=true end
  if settings.reagents==nil then settings.reagents=true end
  settings.cleanup=cleanupModes[settings.cleanup] and settings.cleanup or "manual"
  -- Re-arm explicitly after every login/reload to avoid unattended deletion.
  settings.dryrun=true
  if settings.debug==nil then settings.debug=false end
  if settings.allowgroup==nil then settings.allowgroup=false end
  if settings.clothkeep==nil then settings.clothkeep=false end
  if createIndicator then createIndicator() end
  if refresh then refresh() end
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
 elseif (cmd=="auto" or cmd=="clothkeep" or cmd=="green" or cmd=="blue" or cmd=="epic" or cmd=="soulbound" or cmd=="recipes" or cmd=="reagents" or cmd=="lockboxes" or cmd=="shift" or cmd=="allowgroup" or cmd=="debug" or cmd=="cleanupdebug" or cmd=="notify" or cmd=="minimap" or cmd=="indicator") and (rest=="on" or rest=="off") then settings[cmd]=(rest=="on")
 elseif cmd=="scrolls" and scrollLabels[rest] then settings.scrolls=rest
 elseif cmd=="valuation" and (rest=="raw" or rest=="yield" or rest=="density") then settings.valuation=rest
 elseif cmd=="bandages" and (rest=="on" or rest=="off") then settings.valuation=rest=="on" and "density" or "raw"
 elseif cmd=="clothvalues" then clothValues(); return
 elseif cmd=="price" and tonumber(rest) and tonumber(rest)>=0 and tonumber(rest)<=1000000 then settings.threshold=math.floor(tonumber(rest)*100+0.5)
 elseif cmd=="keep" or cmd=="unkeep" or cmd=="discard" or cmd=="undiscard" then local id=itemID(rest) or tonumber(rest); if id and id>0 and id==math.floor(id) then local list=(cmd=="keep" or cmd=="unkeep") and settings.keep or settings.discard; if cmd=="keep" or cmd=="discard" then list[id]=true else list[id]=nil end; say(cmd.." "..id) else say("Enter a valid item ID or link."); return end
 elseif cmd=="cleanup" and cleanupModes[rest] then cancelCleanup(); settings.cleanup=rest; settings.dryrun=true
 elseif cmd=="dryrun" and (rest=="on" or rest=="off") then cancelCleanup(); settings.dryrun=rest=="on"
 elseif cmd=="stop" then cancelCleanup(); settings.cleanup="manual"; settings.dryrun=true
 elseif cmd=="actual" and (rest=="on" or rest=="off") then manualActual=rest=="on"; scan(); return
 elseif cmd=="preview" then scan(true); return
 elseif cmd=="loot" then loot(true,true); return
 elseif cmd=="lootpreview" then loot(false,true); return
 else status(); say("/vsl [gui|off|value|cloth|auto on/off|shift on/off|allowgroup on/off|debug on/off|price N|valuation raw/yield/density|green on/off|soulbound on/off|recipes on/off|reagents on/off|scrolls off/max/all|lockboxes on/off|actual on/off|preview|loot|lootpreview|cleanup manual/new/full/all|dryrun on/off|stop|keep ID|unkeep ID|discard ID|undiscard ID|cleanupdebug on/off|notify on/off|minimap on/off|indicator on/off]"); return end
 if cmd=="debug" or cmd=="cleanupdebug" or cmd=="notify" or cmd=="minimap" or cmd=="indicator" then
  if refresh then refresh() end
 else cancelCleanup(); if panel and panel:IsShown() then scan() end end
 if refreshIndicator then refreshIndicator() end; status()
end
