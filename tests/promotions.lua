-- Exercise the actual progression code with controlled, unrounded scores.
local ids, players = {1}, {{y=70,o=70,pot=73,x={},ignore="SKIP"}}
local env=setmetatable({
    ids=ids, joueurs=players, indice=1, an=2027, nb75=0,
    clip=function(n,a,b) return math.max(a,math.min(n,b)) end,
    arr=function(n) return math.floor(n+.5) end
}, {__index=_G})
local source=assert(io.open("src/progression.lua","r"))
local code=source:read("*a")
source:close()
local thresholds, compute, review, quota=assert(load(code..[[
return seuilEff,calculerSeuils,souhait,quota
]],"progression","t",env))()

local function player(y,o,n,score)
    return {y=y,o=o,n=n,score=score,base={pot=90},age=24,attente=0,up=0,down=0,
        declin=0,relais=0,star=0,reste=0}
end

-- Empty destination tiers, then partial and full populations at reference scale.
assert(thresholds.E==74 and thresholds.D==82 and thresholds.C==89)
assert(thresholds.B==97 and thresholds.F==70)
local function population(d,c,b)
    for i=1,19343 do
        ids[i]=i
        players[i]={y=i<=d and 82 or i<=d+c and 86 or i<=d+c+b and 89 or 70,o=70}
    end
    compute()
end
population(105,23,8)
assert(thresholds.E==74 and thresholds.D==82 and thresholds.C==89)
population(175,47,12)
assert(thresholds.E==78 and thresholds.D==88 and thresholds.C==91.5)
local border=player(81,82,25,76)
border.up=25
assert(review(border)==81 and border.signal=="GRIS" and border.up==25)
border.score=78
assert(review(border)==82 and border.up==50)
population(210,47,16)
assert(thresholds.E==80 and thresholds.D==88 and thresholds.C==94 and thresholds.B==97)

for _,n in ipairs({0,4}) do
    assert(review(player(81,82,n,nil))==82)
    assert(review(player(81,81,n,nil))==81)
    assert(review(player(80,82,n,nil))==81)
end
for _,n in ipairs({5,24}) do
    local j=player(81,82,n,30.001)
    assert(review(j)==81 and j.relais==1)
    assert(review(j)==82 and j.signal=="RELAIS_FC")
    for _,s in ipairs({0,29.999,30}) do
        j=player(81,82,n,s)
        j.relais=1
        assert(review(j)==81 and j.relais==0 and j.down==0)
        j.score=50
        assert(review(j)==81 and j.relais==1)
        j.o=81
        assert(review(j)==81 and j.relais==0)
    end
end
for _,flag in ipairs({"ignore","transfert","nouveau","anomalie"}) do
    local j=player(81,82,24,55)
    j.relais=1
    j[flag]=true
    review(j)
    assert(j.relais==0)
end
local full=player(81,82,25,80)
full.relais=1
assert(review(full)==81 and full.relais==0 and full.up==25)
assert(review(full)==82 and full.signal=="HAUTE")
assert(review(player(75,76,24,10))==76)
local elite=player(91,92,25,96.99)
for i=1,3 do assert(review(elite)==91 and elite.up==0) end
elite.score=97
assert(review(elite)==91 and review(elite)==91 and review(elite)==92)

-- A native push cannot displace an incumbent when D is at capacity.
local candidate=player(81,82,4,nil)
candidate.cible=review(candidate)
env.ids={1,2}
env.joueurs={candidate,{y=82,cible=82}}
quota({82,1,1})
assert(candidate.cible==81 and candidate.bloque==82)
print("Passed promotion thresholds, appearance boundaries, relay streaks and quota checks.")
