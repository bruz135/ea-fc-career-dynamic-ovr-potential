-- Run from the repository root with Lua 5.4. All game state and output files are synthetic.
local db, files, squads, players, stats = {}, {}, {}, {}, {}
local date = {year=2026, month=7, day=1}
local writes, plans, failAt, last = 0, 0, nil, ""
local gk = {reactions=11, gkdiving=21, gkhandling=21, gkkicking=5, gkpositioning=21, gkreflexes=21}
for i=1,121 do
    local level = ({91,86,75})[i] or (i<=9 and 81 or 64+i%12)
    local team = 100+math.floor((i-1)/12)
    local grade = ({99,35,95})[i] or (60+i%10)
    local p = {playerid=i, birthdate=154674, gender=i==121 and 1 or 0,
        preferredposition1=0, overallrating=level, initial=level, potential=level+3,
        modifier=0, team=team}
    players[i]=p
    if team==100 then squads[i]=true end
    stats[i]={playerid=i,teamid=team,compobjid=i<=60 and 1435 or 821,app=30,avg=30*grade}
end

function db:GetFirstRecord() self.index=1 return 1 end
function db:GetNextValidRecord()
    self.index=self.index+1
    return self.index<=#players and self.index or 0
end
function db:GetRecordFieldValue(i,k)
    local p=players[i]
    if p[k]~=nil then return p[k] end
    return p.initial
end
function db:SetRecordFieldValue(i,k,v)
    writes=writes+1
    if writes==failAt then error("injected write failure") end
    assert(players[i].gender==0 and (gk[k] or k=="overallrating" or k=="potential"))
    assert(v>=1 and v<=99)
    players[i][k]=v
end
local function open(path,mode)
    if mode=="rb" and not files[path] then return nil end
    assert(mode=="wb" or mode=="rb")
    return {
        close=function() return true end,
        write=function(_,text) assert(mode=="wb") files[path]=text return true end,
        read=function(_,what) assert(mode=="rb" and what=="*a") return files[path] end
    }
end
local env=setmetatable({
    require=function(name) assert(name=="imports/other/helpers" or name=="imports/career_mode/helpers") end,
    os={getenv=function(k) if k=="USERPROFILE" then return "TEST" end end},
    io={open=open}, LE={db={GetTable=function(_,key) assert(key=="players") return db end}},
    GetSaveUID=function() return "fictionalcareer001" end,
    IsInCM=function() return true end,
    GetCurrentDate=function() return date end,
    GetUserSeniorTeamPlayerIDs=function() return squads end,
    GetTeamIdFromPlayerId=function(i) return players[i].team end,
    GetPlayerName=function(i) return "Synthetic "..i end,
    GetPlayersStats=function() return stats end,
    PlayerHasDevelopementPlan=function(i) return squads[i] or false end,
    PlayerSetValueInDevelopementPlan=function(i,k,v)
        assert(squads[i] and k~="potential" and players[i][k]==v)
        plans=plans+1
    end,
    MessageBox=function(_,s) last=s end
}, {__index=_G})
local function run(number,expected)
    local path=number==1 and "scripts/FC26_1_Preparer.lua" or "scripts/FC26_2_Appliquer.lua"
    last=""
    assert(loadfile(path,"t",env))()
    assert(last:find(expected,1,true),last)
end
-- The v1.0 history shares the same columns and checksum with a different header.
local function asLegacy(path)
    local txt=assert(files[path]:match("^(.+\n)FIN %x+\n$"))
    txt=txt:gsub("^FCD1%.1,","FCD1,")
    local a,b=1,0
    for i=1,#txt do
        a=(a+txt:byte(i))%65521
        b=(b+a)%65521
    end
    files[path]=txt..string.format("FIN %04x%04x\n",b,a)
end
local function pathFor(suffix)
    for path in pairs(files) do
        if path:sub(-#suffix)==suffix then return path end
    end
    error("Missing file "..suffix)
end
run(1,"Initialisation")
asLegacy(pathFor("_depart.txt"))
run(2,"réservé au bilan")
assert(writes==0)
date.month=6
for season=1,10 do
    date.year=2026+season
    -- Native gains at the E ceiling, including two short seasons and a low score.
    for i,n in ipairs({0,4,5,24,24,25}) do
        local p=players[i+3]
        local st=stats[i+3]
        st.app=n
        st.avg=n*(i==5 and 35 or 85)
        p.initial=82
        p.overallrating=82
        p.potential=85
        for k in pairs(gk) do p[k]=82 end
    end
    local before=writes
    run(1,"Aperçu")
    assert(before==writes,"Preview changed a player")
    if season==1 then
        assert(last:find("Seuils de promotion",1,true))
        local plan=pathFor("_plan.txt")
        local current=files[plan]
        files[plan]=current:gsub("^FCD1%.1|","FCD1|")
        run(2,"périmé")
        assert(writes==before)
        files[plan]=current
        date.day=2
        run(2,"périmé")
        assert(writes==before)
        date.day=1
        failAt=writes+4
        run(2,"injected write failure")
        for i,p in ipairs(players) do
            assert(p.overallrating==p.initial and p.potential==p.initial+3)
            for k in pairs(gk) do assert(db:GetRecordFieldValue(i,k)==p.initial) end
        end
    end
    run(2,"Application contrôlée")
    local count=writes
    run(2,"déjà appliqué")
    assert(writes==count,"Duplicate application")
    for i,p in ipairs(players) do
        local sum=0
        for k,w in pairs(gk) do sum=sum+w*db:GetRecordFieldValue(i,k) end
        assert(math.floor((sum+50)/100)==p.overallrating)
        assert(p.overallrating<=p.potential and p.potential<=95)
    end
    assert(players[121].overallrating==players[121].initial)
    if season==1 then
        assert(players[3].overallrating==76 and players[2].overallrating==86)
        assert(players[3].potential>players[3].initial+3)
    end
    if season==1 then
        assert(players[4].overallrating==82 and players[5].overallrating==82)
        for i=6,9 do assert(players[i].overallrating==81) end
        -- A v1.0 relay cannot prove the former score. Sports streaks must survive.
        asLegacy(pathFor("2027_final.txt"))
    elseif season==2 then
        assert(players[6].overallrating==81 and players[7].overallrating==81)
        assert(players[8].overallrating==81 and players[9].overallrating==82)
    elseif season==3 then
        assert(players[6].overallrating==82 and players[7].overallrating==82)
        assert(players[8].overallrating==81)
    end
    if season==2 then assert(players[2].overallrating==85 and players[2].potential<89) end
    local target=({91,91,92,92,93,93,94,94,95,95})[season]
    assert(players[1].overallrating==target,"Unexpected elite tier in year "..season)
end
assert(plans>0 and writes>0)
print("Passed 10 synthetic seasons, stale preview, rollback, tier changes, POT, cap and duplicate checks.")
