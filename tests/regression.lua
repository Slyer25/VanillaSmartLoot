math.mod=math.fmod; table.getn=function(t) return #t end
local clock=0; local bag={}; local cursor=nil; local frames={}; local named={}; local chat={}; local logs={}; local combat=false
DEFAULT_CHAT_FRAME={AddMessage=function(self,s) table.insert(chat,s) end}; SlashCmdList={}; UISpecialFrames={}; UIParent={GetCenter=function() return 500,400 end}
function CreateFrame(kind,name,parent,template)
 local f={shown=true,scripts={},text='',checked=false}
 local mt={__index=function(t,k) return function() end end}; setmetatable(f,mt)
 function f:SetScript(k,v) self.scripts[k]=v end
 function f:CreateFontString(name) return CreateFrame('font',name) end
 function f:CreateTexture() return CreateFrame('texture') end
 function f:GetCenter() return 510,420 end
 function f:SetText(s) self.text=s end
 function f:GetText() return self.text end
 function f:SetWidth(v) self.width=v end
 function f:SetHeight(v) self.height=v end
 function f:GetFont() return 'Fonts/FRIZQT__.TTF',10,'' end
 function f:SetFont(path,size,flags) self.fontSize=size end
 function f:GetStringWidth() return string.len(self.text)*5 end
 function f:SetOwner(owner,anchor) self.owner=owner end
 function f:AddLine(s) self.lines=self.lines or {}; table.insert(self.lines,s) end
 function f:SetChecked(v) self.checked=v end
 function f:GetChecked() return self.checked end
 function f:Show() self.shown=true end
 function f:Hide() self.shown=false; if self.scripts.OnHide then self.scripts.OnHide() end end
 function f:IsShown() return self.shown end
 table.insert(frames,f); if name then named[name]=f; _G[name]=f end; return f
end
ITEM_SOULBOUND='Soulbound'; ITEM_BIND_QUEST='Quest Item'
function getglobal(k) return _G[k] end
local oldCreate=CreateFrame
function CreateFrame(kind,name,parent,template)
 local f=oldCreate(kind,name,parent,template)
 if kind=='GameTooltip' then
  function f:ClearLines() self.lines={}; for i=1,5 do _G[name..'TextLeft'..i]=nil; _G[name..'TextRight'..i]=nil end end
  function f:SetBagItem(b,s)
   local item=bag[s]; if item[3]=='error' then error('unreadable') end
   if item[3]=='missing' then return end
   self.lines={'Item '..item[1],item[3]==true and 'Soulbound' or 'Binds when equipped'}
   for i,t in ipairs(self.lines) do local v=t; _G[name..'TextLeft'..i]={GetText=function() return v end} end
  end
  function f:NumLines() return #self.lines end
 end
 return f
end
function GetTime() return clock end
function GetContainerNumSlots(b) return b==0 and 4 or 0 end
local function link(id) return '|cffffffff|Hitem:'..id..':0:0:0|h[Item '..id..']|h|r' end
function GetContainerItemLink(b,s) return bag[s] and link(bag[s][1]) end
function GetContainerItemInfo(b,s) if bag[s] then return 'tex',bag[s][2],nil end end
function GetItemInfo(id) return 'Item '..id,link(id),id==25 and 2 or 1,1,'Miscellaneous','Junk',id==25 and 1 or 20 end
function CursorHasItem() return cursor~=nil end; function CursorHasSpell() return nil end; function CursorHasMoney() return nil end
function PickupContainerItem(b,s) cursor=bag[s]; bag[s]=nil end
function DeleteCursorItem() cursor=nil end
function UnitAffectingCombat() return combat end
function GetNumLootItems() return 0 end; function GetNumPartyMembers() return 1 end; function GetNumRaidMembers() return 0 end
function GetLootMethod() return 'freeforall' end; function IsShiftKeyDown() return nil end
GameTooltip=CreateFrame('tooltip'); function GameTooltip:SetText(s) self.text=s; self.lines={} end
VSLSettings={version='0.3.2',mode='value',auto=true,threshold=5000,valuation='density',green=false,blue=true,epic=true,keep={}}
dofile('VendorData.lua'); dofile('VanillaSmartLoot.lua')
local f
for _,v in ipairs(frames) do if v.scripts.OnEvent then f=v end end
assert(f)
local function ev(e,a) event=e; arg1=a; f.scripts.OnEvent() end
local function tick(n) for i=1,n do clock=clock+0.6; f.scripts.OnUpdate() end end
local function cmd(s) SlashCmdList.VANILLASMARTLOOT(s) end
local function click(s) for _,v in ipairs(frames) do if v.text==s and v.shown and v.scripts.OnClick then v.scripts.OnClick(); return end end; error('button not found '..s) end
local function loot(id,n,slot) ev('LOOT_OPENED'); bag[slot]={id,n}; ev('CHAT_MSG_LOOT','You receive loot: '..link(id)..(n>1 and 'x'..n or '')..'.'); ev('LOOT_CLOSED'); tick(6) end
local function pass(s) print('PASS '..s) end
local function seen(sub) for _,s in ipairs(chat) do if string.find(s,sub,1,true) then return true end end return false end
ev('PLAYER_LOGIN'); assert(VSLSettings.mode=='off' and VSLSettings.cleanup=='manual' and VSLSettings.dryrun); pass('safe migration'); cmd('cleanupdebug on')
cmd('gui'); assert(named.VSLConfigFrame:IsShown()); pass('GUI construction')
cmd('cleanup new'); loot(117,2,1); assert(bag[1] and seen('DRY RUN:')); pass('dry run multi-quantity link')
bag={}; cmd('dryrun off'); loot(117,2,1); assert(not bag[1] and seen('Deleted:')); pass('confirmed new stack deletion')
bag={{117,1}}; ev('LOOT_OPENED'); bag[1][2]=2; ev('CHAT_MSG_LOOT','You receive loot: '..link(117)..'.'); ev('LOOT_CLOSED'); tick(6); assert(bag[1][2]==2); pass('preexisting stack retained')
bag={}; ev('LOOT_OPENED'); bag[1]={117,1}; ev('LOOT_CLOSED'); tick(6); assert(bag[1]); pass('unconfirmed loot retained')
bag={}; ev('LOOT_OPENED'); bag[1]={117,1}; ev('CHAT_MSG_LOOT','Other receives loot: '..link(117)..'.'); ev('LOOT_CLOSED'); tick(6); assert(bag[1]); pass('other player loot ignored')
bag={}; cmd('keep 117'); loot(117,1,1); assert(bag[1]); cmd('unkeep 117'); pass('whitelist')
cmd('cleanup full'); cmd('dryrun off'); bag={{117,1},{117,1},{117,1}}; loot(117,1,4); local n=0; for i=1,4 do if bag[i] then n=n+1 end end; assert(n==3); pass('full mode one stack only')
cmd('cleanup all'); cmd('dryrun off'); bag={{117,1},{117,1}}; loot(117,1,3); assert(not bag[1] and not bag[2] and not bag[3]); pass('all mode queue')
cmd('cleanup manual'); bag={{117,1},{117,2}}; cmd('price 50'); click('Delete All'); assert(bag[1] and bag[2]); click('CONFIRM ALL'); tick(8); assert(not bag[1] and not bag[2]); pass('bulk double confirmation')
bag={{117,1}}; cmd('price 50'); click('Delete'); assert(bag[1]); click('CONFIRM'); tick(3); assert(not bag[1]); pass('individual double confirmation')
bag={{117,1}}; cmd('price 50'); click('Keep'); assert(VSLSettings.keep[117] and bag[1]); pass('row protection')
bag={}; cmd('cleanup new'); cmd('dryrun off'); cmd('green on'); loot(25,1,1); assert(bag[1]); cmd('green off'); bag={}; loot(25,1,1); assert(not bag[1]); pass('green protection toggle')
bag={}; combat=true; loot(25,1,1); assert(bag[1]); combat=false; tick(5); assert(not bag[1] and seen('Combat ended; resuming cleanup.')); pass('combat pauses then resumes automatic deletion')
bag={}; cursor={25,1}; loot(25,1,1); assert(bag[1] and cursor); cursor=nil; pass('busy cursor blocks deletion')
bag={}; ev('LOOT_OPENED'); bag[1]={25,2}; ev('CHAT_MSG_LOOT','You receive loot: '..link(25)..'.'); ev('LOOT_CLOSED'); tick(6); assert(bag[1]); pass('unmatched loot quantity retained')
cmd('stop'); bag={}; loot(25,1,1); assert(bag[1] and VSLSettings.cleanup=='manual' and VSLSettings.dryrun); pass('stop cancels automatic cleanup')

cmd('unkeep 117'); cmd('cleanup new'); cmd('dryrun off'); bag={}; combat=true; loot(117,1,1); assert(bag[1]);
combat=false; ev('LOOT_OPENED'); bag[2]={25,1}; ev('CHAT_MSG_LOOT','You receive loot: '..link(25)..'.'); tick(2); assert(bag[1] and bag[2]); ev('LOOT_CLOSED'); tick(10); assert(not bag[1] and not bag[2]); pass('paused queue survives another loot window with different item')
bag={}; combat=true; loot(117,1,1); bag[1][2]=2; combat=false; tick(5); assert(bag[1][2]==2); pass('changed count while paused cancels deletion')
bag={}; combat=true; loot(117,1,1); cmd('stop'); combat=false; tick(5); assert(bag[1]); pass('Stop cancels paused queue')
cmd('cleanup all'); cmd('dryrun off'); bag={}; combat=true; loot(117,1,1); combat=false; tick(5); assert(not bag[1]); pass('entire inventory resumes after combat')
cmd('cleanup full'); cmd('dryrun off'); combat=true; bag={{117,1},{117,1},{117,1}}; loot(117,1,4); bag[4]=nil; combat=false; tick(5); assert(bag[1] and bag[2] and bag[3]); pass('bags full rechecks free slots after combat')
VSLSettings.version='0.4.0'; VSLSettings.cleanup='new'; VSLSettings.threshold=10000; VSLSettings.keep[117]=true; VSLSettings.dryrun=false; ev('PLAYER_LOGIN'); assert(VSLSettings.version=='0.5.4' and VSLSettings.cleanup=='new' and VSLSettings.threshold==10000 and VSLSettings.keep[117] and VSLSettings.dryrun); pass('0.4.0 migration preserves mode threshold whitelist and rearms dry run')

assert(VSLSettings.soulbound==true); pass('soulbound defaults on after migration')
cmd('unkeep 117'); cmd('cleanup all'); cmd('dryrun off'); bag={{25,1,true},{25,1,false}}; loot(117,1,3); assert(bag[1] and not bag[2] and not bag[3]); pass('bound and unbound copies of same ID handled independently')
cmd('cleanup manual'); bag={{25,1,true},{25,1,false}}; cmd('price 50'); click('Delete All'); click('CONFIRM ALL'); tick(6); assert(bag[1] and not bag[2]); pass('bulk protects soulbound')
bag={{25,1,false}}; cmd('price 50'); click('Delete'); bag[1][3]=true; click('CONFIRM'); tick(3); assert(bag[1]); pass('binding changed after confirmation blocks deletion')
cmd('cleanup all'); cmd('dryrun off'); bag={{25,1,'error'},{25,1,'missing'}}; loot(117,1,3); assert(bag[1] and bag[2] and not bag[3]); pass('unreadable tooltip fails closed')
cmd('soulbound off'); bag={{25,1,true}}; loot(117,1,2); assert(not bag[1]); ev('PLAYER_LOGIN'); assert(VSLSettings.soulbound==false and VSLSettings.dryrun); pass('explicit disable persists; dry run rearms')

assert(VSLSettings.recipes==true); pass('recipes default protected')
local oldInfo=GetItemInfo
function GetItemInfo(id) if id==117 then return 'Test recipe',link(id),1,1,'Recipe','Leatherworking',1 end; return oldInfo(id) end
cmd('soulbound on'); cmd('cleanup all'); cmd('dryrun off'); bag={}; loot(117,1,1); assert(bag[1]); pass('recipe retained by default')
cmd('recipes off'); bag={}; loot(117,1,1); assert(not bag[1]); pass('unprotected recipe automatically deleted')
bag={{117,1,true}}; loot(25,1,2); assert(bag[1] and not bag[2]); pass('soulbound protection overrides recipe setting')
cmd('keep 117'); bag={}; loot(117,1,1); assert(bag[1]); cmd('unkeep 117'); pass('whitelist overrides recipe setting')
cmd('cleanup manual'); cmd('price 50'); click('Delete All'); click('CONFIRM ALL'); tick(6); assert(not bag[1]); pass('recipe eligible for manual bulk cleanup')
VSLSettings.version='0.4.2'; VSLSettings.recipes=nil; ev('PLAYER_LOGIN'); assert(VSLSettings.recipes and VSLSettings.version=='0.5.4' and VSLSettings.cleanup=='manual'); pass('v0.4.2 migration')
cmd('recipes off'); ev('PLAYER_LOGIN'); assert(VSLSettings.recipes==false and VSLSettings.dryrun); pass('recipe setting persists')
assert(named.VSLCheckrecipes); named.VSLCheckrecipes:SetChecked(1); named.VSLCheckrecipes.scripts.OnClick(); assert(VSLSettings.recipes); pass('recipe GUI toggle')
-- v0.5 additions
cmd('stop'); cmd('price 0'); cmd('green off'); cmd('soulbound on'); cmd('recipes on'); cmd('discard 25'); bag={}; cmd('cleanup all'); cmd('dryrun off'); loot(25,1,1); assert(not bag[1]); pass('blacklist ignores threshold for eligible item')
bag={}; cmd('keep 25'); loot(25,1,1); assert(bag[1]); cmd('unkeep 25'); pass('whitelist overrides blacklist')
bag={}; cmd('green on'); loot(25,1,1); assert(not bag[1]); cmd('green off'); pass('blacklist overrides rarity')
bag={{25,1,true}}; loot(117,1,2); assert(not bag[1]); pass('blacklist overrides soulbound')
cmd('discard 117'); bag={}; loot(117,1,1); assert(not bag[1]); pass('blacklist overrides recipe protection')
cmd('discard 6948'); bag={}; loot(6948,1,1); assert(bag[1]); pass('hearthstone overrides blacklist')
cmd('discard 999999'); bag={}; loot(999999,1,1); assert(not bag[1]); pass('blacklist overrides unknown price')
cmd('cleanup new'); cmd('dryrun off'); bag={{25,1}}; ev('LOOT_OPENED'); bag[2]={25,1}; ev('CHAT_MSG_LOOT','You receive loot: '..link(25)..'.'); ev('LOOT_CLOSED'); tick(6); assert(bag[1] and bag[2]); pass('blacklist respects new-only scope')
cmd('cleanup full'); cmd('dryrun off'); bag={}; loot(25,1,1); assert(bag[1]); pass('blacklist respects full-only scope')
cmd('cleanup all'); cmd('dryrun on'); bag={}; loot(25,1,1); assert(bag[1]); pass('blacklist respects dry run')
cmd('undiscard 25'); cmd('dryrun off'); bag={}; loot(25,1,1); assert(bag[1]); pass('blacklist removal returns to threshold')
cmd('discard 25'); cmd('notify off'); cmd('cleanupdebug off'); cmd('debug off'); chat={}; bag={}; loot(25,1,1); assert(not bag[1] and not seen('Deleted:') and not seen('Deletion requested:') and not seen('Self loot evidence:')); pass('notifications and debug off independently')
cmd('notify on'); chat={}; bag={}; loot(25,1,1); assert(not bag[1] and seen('Deleted:') and not seen('Deletion requested:') and not seen('Loot start:')); pass('notify only confirmed deletions')
cmd('notify off'); cmd('cleanupdebug on'); chat={}; bag={}; loot(25,1,1); assert(not bag[1] and seen('Deletion requested:') and not seen('Deleted:') and not seen('Loot start:')); pass('cleanup debug independent of loot debug')
cmd('cleanupdebug off'); cmd('debug on'); chat={}; bag={}; loot(25,1,1); assert(not bag[1] and seen('Loot start:') and not seen('Deletion requested:') and not seen('Deleted:')); pass('loot debug independent of cleanup debug')
cmd('stop'); click('Lists'); click('Always discard'); named.VSLWhitelistInput:SetText('4585'); click('Add'); assert(VSLSettings.discard[4585]); pass('blacklist GUI add')
click('Always keep'); named.VSLWhitelistInput:SetText(link(4337)); click('Add'); assert(VSLSettings.keep[4337]); pass('whitelist GUI link input')
-- first displayed keep entry is 4337 in this fixture
click('Remove'); assert(not VSLSettings.keep[4337]); pass('whitelist GUI removal')
click('Always discard'); click('Remove'); assert(not VSLSettings.discard[25]); pass('blacklist GUI removal')
click('Advanced'); assert(named.VSLCheckminimap and named.VSLCheckindicator and named.VSLChecknotify); cmd('minimap off'); assert(not named.VSLMinimapButton:IsShown()); cmd('minimap on'); assert(named.VSLMinimapButton:IsShown()); pass('minimap visibility')
cmd('indicator off'); assert(not named.VSLStatusIndicator:IsShown()); cmd('indicator on'); assert(named.VSLStatusIndicator:IsShown()); pass('indicator visibility')
VSLSettings.version='0.4.3'; VSLSettings.cleanup='new'; VSLSettings.threshold=8000; VSLSettings.soulbound=false; VSLSettings.recipes=false; VSLSettings.keep[4337]=true; VSLSettings.dryrun=false; ev('PLAYER_LOGIN'); assert(VSLSettings.version=='0.5.4' and VSLSettings.cleanup=='new' and VSLSettings.threshold==8000 and VSLSettings.keep[4337] and VSLSettings.soulbound==false and VSLSettings.recipes==false and VSLSettings.dryrun); pass('0.4.3 migration preserves settings')
VSLSettings.dryrun=false; ev('PLAYER_LOGIN'); assert(VSLSettings.dryrun and VSLSettings.discard[4585] and VSLSettings.notify==false and VSLSettings.debug==true and VSLSettings.cleanupdebug==false and VSLSettings.minimap and VSLSettings.indicator); pass('0.5.0 settings persist and dry run rearms')
-- v0.5.1 additions: use actual Vanilla stack sizes in the new fixtures.
local prevInfo=GetItemInfo
function GetItemInfo(id)
 if id==10285 then return 'Shadow Silk',link(id),1,1,'Trade Goods','Other',10 end
 if id==10305 or id==954 then return 'Scroll',link(id),1,1,'Consumable','Other',5 end
 if id==4636 or id==13875 then return 'Lockbox',link(id),2,1,'Miscellaneous','Junk',1 end
 return prevInfo(id)
end
cmd('stop'); click('Cleanup'); cmd('price 80'); cmd('green off'); cmd('blue off'); cmd('soulbound on'); cmd('unkeep 10285'); cmd('undiscard 10285'); cmd('undiscard 117'); cmd('actual off'); bag={{10285,1}}; chat={}; cmd('preview'); assert(seen('0 candidate(s)')); pass('potential keeps partial Shadow Silk stack')
named.VSLActualStack:SetChecked(1); named.VSLActualStack.scripts.OnClick(); chat={}; cmd('preview'); assert(seen('1 candidate(s)')); pass('manual actual checkbox exposes partial stack')
click('Delete All'); assert(bag[1]); click('CONFIRM ALL'); tick(6); assert(not bag[1]); pass('actual bulk requires confirmation and deletes')
bag={{10285,8}}; chat={}; cmd('preview'); assert(seen('0 candidate(s)')); pass('actual value exactly at threshold retained')
bag={{10285,1,true}}; chat={}; cmd('preview'); assert(seen('0 candidate(s)')); pass('actual mode respects soulbound')
bag={{10285,1}}; cmd('keep 10285'); chat={}; cmd('preview'); assert(seen('0 candidate(s)')); cmd('unkeep 10285'); pass('actual mode respects whitelist')
cmd('cleanup all'); cmd('dryrun off'); bag={}; loot(10285,1,1); assert(bag[1]); pass('automatic entire inventory ignores actual flag')
cmd('cleanup new'); cmd('dryrun off'); bag={}; loot(10285,1,1); assert(bag[1]); pass('automatic new loot ignores actual flag')
cmd('cleanup full'); cmd('dryrun off'); bag={{10285,1},{10285,1},{10285,1}}; loot(10285,1,4); assert(bag[1] and bag[2] and bag[3] and bag[4]); pass('automatic bags full ignores actual flag')
cmd('stop'); bag={{10285,1}}; click('Delete All'); bag[1][2]=8; click('CONFIRM ALL'); tick(6); assert(bag[1][2]==8); pass('actual bulk revalidates quantity')
cmd('actual on'); ev('PLAYER_LOGIN'); chat={}; cmd('preview'); assert(seen('0 candidate(s)') and named.VSLActualStack:GetChecked()==0); pass('actual mode resets on reload')
assert(VSLSettings.scrolls=='max' and VSLSettings.lockboxes==false); pass('new protection defaults')
cmd('price 80'); cmd('cleanup all'); cmd('dryrun off'); bag={{10305,1}}; loot(954,1,2); assert(bag[1] and not bag[2]); pass('rank IV retained and rank I discarded')
cmd('discard 10305'); bag={}; loot(10305,1,1); assert(not bag[1]); pass('blacklist overrides scroll protection')
cmd('undiscard 10305'); cmd('scrolls all'); bag={}; loot(954,1,1); assert(bag[1]); pass('all scrolls protection')
cmd('scrolls off'); bag={}; loot(10305,1,1); assert(not bag[1]); pass('scroll protection off')
cmd('lockboxes off'); bag={}; loot(4636,1,1); assert(not bag[1]); pass('lockbox default value filtering')
cmd('lockboxes on'); bag={{4636,1}}; loot(13875,1,2); assert(bag[1] and bag[2]); pass('lockbox and ironbound chest protected')
cmd('scrolls max'); ev('PLAYER_LOGIN'); assert(VSLSettings.scrolls=='max' and VSLSettings.lockboxes and VSLSettings.dryrun); pass('new protection settings persist')
named.VSLStatusIndicator.scripts.OnDragStop(); named.VSLConfigFrame.scripts.OnDragStop(); assert(VSLSettings.indicatorPosition.x==10 and VSLSettings.panelPosition.y==20); pass('drag saves positions')
-- v0.5.2 compact indicator and upgrade regression checks.
local ind=named.VSLStatusIndicator; local indText=named.VSLStatusIndicatorText
local function tooltipHas(s) for _,v in ipairs(GameTooltip.lines or {}) do if string.find(v,s,1,true) then return true end end return false end
cmd('stop'); assert(indText:GetText()=='VSL: MAN' and ind.height==14 and ind.width==50 and indText.fontSize==9); pass('compact manual indicator')
cmd('cleanup new'); assert(indText:GetText()=='VSL: DRY'); pass('compact dry-run indicator')
ind.scripts.OnEnter(); assert(GameTooltip:IsShown() and tooltipHas('Status: DRY RUN') and tooltipHas('Cleanup: New loot only') and tooltipHas('Auto dry run: On') and tooltipHas('Threshold:') and tooltipHas('Loot filter:')); pass('full indicator tooltip')
cmd('cleanup full'); assert(indText:GetText()=='VSL: DRY' and tooltipHas('Cleanup: Bags full')); cmd('price 123'); assert(tooltipHas('Threshold: 1g 23s 00c')); pass('tooltip refreshes without label change')
cmd('dryrun off'); assert(indText:GetText()=='VSL: AUTO' and tooltipHas('Status: ACTIVE')); pass('compact active indicator')
combat=true; tick(1); assert(indText:GetText()=='VSL: PAUSE' and ind.width==60 and tooltipHas('PAUSED (combat)')); combat=false; tick(1); assert(indText:GetText()=='VSL: AUTO'); pass('combat pause and resume indicator')
ind.scripts.OnLeave(); assert(not GameTooltip:IsShown()); ind.scripts.OnEnter(); cmd('indicator off'); assert(not ind:IsShown() and not GameTooltip:IsShown()); cmd('indicator on'); assert(ind:IsShown() and not GameTooltip:IsShown()); pass('indicator hide clears tooltip')
VSLSettings.version='0.5.1'; VSLSettings.cleanup='new'; VSLSettings.mode='value'; VSLSettings.valuation='yield'; VSLSettings.green=true; VSLSettings.threshold=12300; VSLSettings.dryrun=false; ev('PLAYER_LOGIN'); assert(VSLSettings.version=='0.5.4' and VSLSettings.cleanup=='new' and VSLSettings.mode=='value' and VSLSettings.valuation=='yield' and VSLSettings.green and VSLSettings.threshold==12300 and VSLSettings.dryrun and VSLSettings.indicatorPosition.x==10 and VSLSettings.panelPosition.y==20); pass('0.5.1 upgrade preserves settings and positions')
VSLSettings.dryrun=false; ev('PLAYER_LOGIN'); assert(VSLSettings.version=='0.5.4' and VSLSettings.mode=='value' and VSLSettings.cleanup=='new' and VSLSettings.valuation=='yield' and VSLSettings.green and VSLSettings.dryrun); pass('0.5.2 reload preserves settings and rearms dry run')
-- v0.5.3: explicit discard, unknown value and safety boundaries.
local originalInfo=GetItemInfo
function GetItemInfo(id)
 if id==8623 then return 'OOX-17/TN Distress Beacon',link(id),2,1,'Quest','Quest',1 end
 if id==11078 then return 'Relic Coffer Key',link(id),1,1,'Key','Key',20 end
 if id==999998 then return 'Test Bag',link(id),1,1,'Container','Bag',1 end
 if id==999997 then return nil end
 return originalInfo(id)
end
cmd('stop'); cmd('price 0'); cmd('soulbound on'); cmd('green on'); cmd('recipes on'); cmd('lockboxes on')
cmd('discard 8623'); cmd('discard 11078'); cmd('discard 999998'); cmd('discard 999997')
bag={{8623,1,true},{11078,4},{999998,1},{999997,1}}; chat={}; cmd('preview')
assert(seen('2 candidate(s)') and seen('N/A')); pass('beacon and coffer key eligible without vendor prices; bags and uncached items protected')
click('Delete All'); assert(bag[1] and bag[2] and seen('2 unpriced stack(s)')); click('CONFIRM ALL'); tick(6)
assert(not bag[1] and not bag[2] and bag[3] and bag[4]); pass('bulk removes unpriced explicit discard without arithmetic errors')
cmd('keep 8623'); bag={{8623,1,true}}; chat={}; cmd('preview'); assert(seen('0 candidate(s)')); cmd('unkeep 8623'); pass('whitelist beats explicit discard')
bag={{8623,1,true}}; cmd('price 0'); click('Delete'); click('CONFIRM'); tick(3); assert(not bag[1]); pass('manual single delete unpriced bound item')
cmd('cleanup all'); cmd('dryrun on'); bag={}; chat={}; loot(8623,1,1); assert(bag[1] and seen('DRY RUN:') and seen('N/A')); pass('unpriced explicit discard respects dry run')
cmd('dryrun off'); bag={}; loot(11078,4,1); assert(not bag[1]); pass('automatic explicit discard of coffer keys')
cmd('recipes off'); cmd('price 80'); cmd('cleanup full'); cmd('dryrun off'); bag={{117,1},{117,1},{117,1}}; chat={}; cmd('preview'); assert(seen('3 candidate(s)')); loot(11078,4,4); assert(bag[1] and bag[2] and bag[3] and not bag[4]); cmd('recipes on'); pass('bags full prioritizes explicit discard over eligible low-value items')
cmd('cleanup new'); cmd('dryrun off'); bag={{11078,2}}; ev('LOOT_OPENED'); bag[1][2]=4; ev('CHAT_MSG_LOOT','You receive loot: '..link(11078)..'x2.'); ev('LOOT_CLOSED'); tick(6); assert(bag[1][2]==4); pass('new-only protects existing explicit discard stack')
cmd('stop'); bag={{8623,1,true}}; cmd('undiscard 8623'); chat={}; cmd('preview'); assert(seen('0 candidate(s)')); pass('removing explicit discard restores normal protection')
cmd('discard 8623'); VSLSettings.version='0.5.2'; VSLSettings.dryrun=false; chat={}; ev('PLAYER_LOGIN'); assert(VSLSettings.version=='0.5.4' and VSLSettings.discard[8623] and VSLSettings.discard[11078] and VSLSettings.dryrun and seen('Review your blacklist')); pass('upgrade preserves blacklist and warns with dry run rearmed')
cmd('cleanup manual'); cmd('actual on'); bag={{11078,4}}; chat={}; cmd('preview'); assert(seen('1 candidate(s)') and seen('N/A')); pass('manual actual mode includes unpriced blacklist')
cmd('undiscard 11078'); chat={}; cmd('preview'); assert(seen('0 candidate(s)')); pass('unpriced key without explicit discard remains protected')
cmd('discard 4636'); cmd('lockboxes on'); bag={{4636,1}}; chat={}; cmd('preview'); assert(seen('1 candidate(s)')); pass('blacklist overrides lockbox protection')

-- v0.5.4: exercise spell reagent protection even for items not typed as reagents.
cmd('stop'); cmd('price 80'); cmd('green off'); cmd('soulbound off')
VSLSettings.version='0.5.3'; VSLSettings.reagents=nil; VSLSettings.cleanup='all'; VSLSettings.dryrun=false
ev('PLAYER_LOGIN'); assert(VSLSettings.version=='0.5.4' and VSLSettings.reagents and VSLSettings.cleanup=='all' and VSLSettings.dryrun); pass('reagent default on after 0.5.3 migration')
local reagentIds={17030,17057,17058,17020,17031,17032,17056,17028,17029,17021,17026,17034,17035,17036,17037,17038,17033,21177,5140,5530,6265,5565,16583}
local reagentInfo=GetItemInfo
function GetItemInfo(id)
 if id==999996 then return 'Custom reagent',link(id),1,1,'Reagent','Other',20 end
 return reagentInfo(id)
end
-- Force a low known value and ordinary item type to isolate the ID guard.
for _,id in ipairs(reagentIds) do VSLVendorData[id]='1,20' end
VSLVendorData[999996]='1,20'
cmd('cleanup all'); cmd('dryrun off')
for _,id in ipairs(reagentIds) do bag={}; loot(id,1,1); assert(bag[1] and bag[1][1]==id,'unprotected reagent '..id) end
pass('all known Vanilla spell reagent IDs protected in automatic cleanup')
bag={}; loot(999996,1,1); assert(bag[1]); pass('Reagent item type fallback')
cmd('cleanup new'); cmd('dryrun off'); bag={}; loot(17058,1,1); assert(bag[1]); pass('new loot protects Fish Oil')
cmd('cleanup full'); cmd('dryrun off'); bag={{17057,1},{17030,1},{17056,1}}; loot(17058,1,4); assert(bag[1] and bag[2] and bag[3] and bag[4]); pass('bags full retains all reagents')
cmd('stop'); cmd('actual on'); bag={{17057,1},{17058,1},{17030,1},{25,1}}; chat={}; cmd('preview'); assert(seen('1 candidate(s)')); click('Delete All'); click('CONFIRM ALL'); tick(6); assert(bag[1] and bag[2] and bag[3] and not bag[4]); pass('manual actual bulk protects reagents')
cmd('discard 17058'); bag={{17058,1}}; cmd('preview'); click('Delete'); click('CONFIRM'); tick(3); assert(not bag[1]); pass('explicit discard overrides reagent protection')
cmd('keep 17058'); bag={{17058,1}}; chat={}; cmd('preview'); assert(seen('0 candidate(s)')); cmd('unkeep 17058'); cmd('undiscard 17058'); pass('whitelist wins over reagent blacklist')
cmd('reagents off'); ev('PLAYER_LOGIN'); assert(VSLSettings.reagents==false); cmd('cleanup all'); cmd('dryrun off'); bag={}; loot(17058,1,1); assert(not bag[1]); pass('disabled reagent filter persists and permits normal cleanup')
assert(named.VSLCheckreagents); named.VSLCheckreagents:SetChecked(1); named.VSLCheckreagents.scripts.OnClick(); assert(VSLSettings.reagents); bag={}; loot(17058,1,1); assert(bag[1]); pass('GUI reagent toggle restores protection')
