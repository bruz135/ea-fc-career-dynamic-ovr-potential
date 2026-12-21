-- Les statistiques sont des cumuls par compétition. Les sélections sont exclues.
local stats=GetPlayersStats()
assert(type(stats)=="table" and next(stats),"Statistiques absentes. Ne passe pas à la saison suivante avant le bilan.")
local clubs={}
for _,id in ipairs(ids) do
    local j=joueurs[id]
    if not j.ignore then
        local c=clubs[j.club] or {ovrs={}}
        clubs[j.club]=c;c.ovrs[#c.ovrs+1]=j.o
    end
end
for _,v in ipairs(stats) do
    local j=joueurs[tonumber(v.playerid)]
    local eq,comp,n,s=tonumber(v.teamid),tonumber(v.compobjid),tonumber(v.app),tonumber(v.avg)
    if j and not j.ignore and not SELECTIONS[comp] then
        if LIGUES[comp] or COUPES[comp] then
            local key=tostring(comp).."-"..tostring(eq)
            if not entier(n) or n<0 or j.seen[key] or (n>0 and (not eq or not s or s<=0 or s>100*n)) then
                j.anomalie=true
            else
                j.seen[key]=true
                if n>0 then
                    j.n=j.n+n;j.points=j.points+s
                    if eq~=j.club then j.transfert=true end
                end
                if LIGUES[comp] and eq==j.club then
                    local c=clubs[j.club]
                    if c.l and c.l~=comp then c.ambigu=true else c.l=comp end
                end
            end
        elseif n and n>0 then j.anomalie=true end
    end
end
stats=nil
for _,c in pairs(clubs) do
    table.sort(c.ovrs,function(a,b) return a>b end)
    local s=0
    for i=1,math.min(11,#c.ovrs) do s=s+c.ovrs[i] end
    c.avg=s/math.min(11,#c.ovrs)
end
local joueursNotes,parPoste,leagues={},{},{}
local function creeLigue(l)
    leagues[l]=leagues[l] or {n=0,sum=0,teams={},nb=0}
    return leagues[l]
end
local minimum=30
local eligibles=0
for _,id in ipairs(ids) do
    local j=joueurs[id]
    local c=clubs[j.club]
    if not j.ignore and not j.anomalie and not j.transfert and c and not c.ambigu and j.n>=5 then
        j.l=c.l or 0
        j.note=j.points/(10*j.n)
        j.co=c.avg-math.max(0,j.o-(c.ovrs[12] or j.o))/11
        joueursNotes[#joueursNotes+1]=j
        if j.n>=25 then
            parPoste[j.pos]=(parPoste[j.pos] or 0)+1;eligibles=eligibles+1
        end
    end
end
assert(eligibles>=80,"Trop peu de saisons complètes dans les compétitions reconnues. Vérifie les stats et les identifiants des championnats.")
if eligibles<700 then minimum=10 end
local refs={}
for _,j in ipairs(joueursNotes) do
    if (parPoste[j.pos] or 0)>=minimum and j.n>=25 then
        refs[#refs+1]=j
        local l=creeLigue(j.l)
        if not l.teams[j.club] then
            l.teams[j.club]=true;l.sum=l.sum+clubs[j.club].avg;l.nb=l.nb+1
        end
    end
end
assert(#refs>=80,"Référence par poste trop petite pour calculer le bilan.")
for _,j in ipairs(joueursNotes) do
    local l=leagues[j.l];j.ecartClub=(l and j.l~=0) and j.co-l.sum/l.nb or 0
    j.z={};j.pct={};j.rang={};j.dev={}
end
-- Seules les saisons de 25 matchs et plus composent la référence.
local function classement(k,coef)
    local g={}
    local function corr(j) return j.note-clip(coef*j.ecartClub,-.15,.15) end
    for _,j in ipairs(refs) do
        local a=g[j.pos] or {n=0,s=0,q=0}
        local v=corr(j)
        a.n=a.n+1;a.s=a.s+v;a.q=a.q+v*v;g[j.pos]=a
    end
    for _,a in pairs(g) do
        a.sd=math.sqrt(math.max(0,(a.q-a.s*a.s/a.n)/(a.n-1)))
        assert(a.sd>1e-7,"Notes de référence identiques. Calcul suspendu.")
    end
    local niveaux={}
    for _,j in ipairs(joueursNotes) do
        local a=g[j.pos]
        if a then
            j.z[k]=(corr(j)-a.s/a.n)/a.sd
            if j.n>=25 then niveaux[#niveaux+1]=arr(j.z[k]*1e10) end
        end
    end
    table.sort(niveaux)
    local function borne(v,sup)
        local l,h=1,#niveaux+1
        while l<h do
            local m=math.floor((l+h)/2)
            if niveaux[m]<v or (sup and niveaux[m]==v) then l=m+1 else h=m end
        end
        return l-1
    end
    for _,j in ipairs(joueursNotes) do
        if j.z[k] then
            local v=arr(j.z[k]*1e10)
            local h=borne(v,true)
            j.pct[k]=50*(borne(v,false)+h)/#niveaux
            j.rang[k]=#niveaux-h+1
        end
    end
end
for k,coef in ipairs({0,.02,.01,.03}) do classement(k,coef) end
-- Prior d'OVR pour les petits échantillons. Le score est déjà normalisé par poste.
local function tranche(y)
    for i,m in ipairs({65,69,72,74,75,77,79,81,83,85,88}) do if y<=m then return i end end
    return 12
end
local prior={}
for b=1,12 do
    local s,n=0,0
    for dist=0,11 do
        for _,j in ipairs(joueursNotes) do
            if j.pct[2] and math.abs(tranche(j.y)-b)==dist then s=s+j.pct[2];n=n+1 end
        end
        if n>=35 then break end
    end
    prior[b]=s/n
end
for _,j in ipairs(joueursNotes) do
    if j.pct[2] then
        local centre=prior[tranche(j.y)]
        j.score=centre+math.min(1,j.n/25)*(j.pct[2]-centre)
    end
end
-- POT. Première comparaison avec les attentes liées à l'OVR, seconde avec les joueurs
-- des autres clubs, à force relative comparable. Les cinq tests doivent concorder.
for _,l in pairs(leagues) do l.y=0;l.co=0;l.z={0,0,0,0};l.xx=0;l.xz={0,0,0,0} end
for _,j in ipairs(refs) do
    local l=leagues[j.l]
    l.n=l.n+1;l.y=l.y+j.y;l.co=l.co+j.co
    for k=1,4 do l.z[k]=l.z[k]+j.z[k] end
end
local xx,xz=0,{0,0,0,0}
for _,j in ipairs(refs) do
    local l=leagues[j.l]
    j.dx=j.y-l.y/l.n;j.dc=j.co-l.co/l.n;j.dz={}
    l.xx=l.xx+j.dx*j.dx;xx=xx+j.dx*j.dx
    for k=1,4 do
        j.dz[k]=j.z[k]-l.z[k]/l.n
        local a=j.dx*j.dz[k]
        l.xz[k]=l.xz[k]+a;xz[k]=xz[k]+a
    end
end
local function voisins(j)
    local dist,other={},{}
    for _,p in ipairs(refs) do
        if p.club~=j.club then
            local v=(j.dx-p.dx)^2+(j.dc-p.dc)^2
            dist[#dist+1]=v;other[#other+1]=p
        end
    end
    if #dist<80 then return nil end
    local sorted={}
    for i,v in ipairs(dist) do sorted[i]=v end
    table.sort(sorted)
    local b={}
    for _,n in ipairs({30,50,80}) do
        local s,nb=0,0
        for i,v in ipairs(dist) do if v<=sorted[n] then s=s+other[i].dz[1];nb=nb+1 end end
        b[n]=j.dz[1]-s/nb
    end
    return b
end
local function signalPot(j)
    local l=leagues[j.l]
    if j.pot<j.o or j.l==0 or l.n<20 or xx<1e-6 then return "PAUSE" end
    local b=voisins(j)
    if not b then return "PAUSE" end
    local verdict,exception=nil,true
    for _,test in ipairs({{2,50},{3,50},{4,50},{2,30},{2,80}}) do
        local k,n=test[1],test[2]
        local pente=(xx-l.xx>1e-6) and ((xz[k]-l.xz[k])/(xx-l.xx)) or (xz[k]/xx)
        local ecart=(j.dz[k]-pente*j.dx+b[n])/2
        local fort=j.o>=92 and 99 or 97
        local haut=j.pct[1]>=50 and ecart>=1+.05*clip(j.pot-j.o,0,10)
        local elite=j.pct[1]>=fort and j.pct[k]>=fort and ecart>=0
        local v=((haut or elite) and j.pot<95) and 1 or (ecart<=-1 and -1 or 0)
        if verdict and v~=verdict then return "GRIS" end
        verdict=v
        exception=exception and haut and j.age<=23 and j.pct[1]>=97 and ecart>=2
    end
    if verdict==1 then return exception and "REVELATION" or "HAUT" end
    return verdict==-1 and "BAS" or "NEUTRE"
end
for _,j in ipairs(refs) do j.signalPot=signalPot(j) end

