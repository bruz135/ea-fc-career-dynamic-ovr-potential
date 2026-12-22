-- FC 26 · Carrière Manager masculine hors ligne · v1.1 · 1/2 INITIALISATION ET APERÇU
local APPLIQUER=false
-- Lancer le 1 au début de la carrière puis sauvegarder. Jouer normalement.
-- Après le dernier match en mai ou juin, avant la remise à zéro, sauvegarder
-- dans un emplacement séparé, relancer le 1 puis le 2 à la même date.
-- Relancer le 1 le même jour après rechargement pour vérifier les valeurs.
-- Le 1 appelle GetSaveUID, qui peut créer un identifiant dans la carrière.
-- Aucune écriture de note par le 1. Le 2 écrit les champs en mémoire.
-- Ne pas utiliser en ligne. Ne pas avancer le temps pendant l'exécution.
-- Le CSV est lisible. Conserver tous les fichiers FCD1 du dossier ensemble.
-- Pour deux simulations issues d'une même copie, utiliser deux BRANCHE distinctes.
local BRANCHE="A"  -- même libellé dans les deux scripts, lettres et chiffres
local DOSSIER=""   -- sinon Bureau Windows ou dossier utilisateur, ex. [[D:\FC26]]
local function message(s)
    if LOGGER then pcall(function() LOGGER:LogInfo("[FCD1] "..s) end) end
    if type(MessageBox)=="function" then MessageBox("FC 26 - OVR et potentiel",s) else print(s) end
end
local function main()
require 'imports/other/helpers'
require 'imports/career_mode/helpers'
assert(IsInCM(),"Ouvre ta carrière Manager hors ligne.")
local d=GetCurrentDate()
local date=string.format("%04d%02d%02d",d.year,d.month,d.day)
local an=d.year+(d.month>=7 and 1 or 0)
local fin=d.month==5 or d.month==6
assert(not APPLIQUER or fin,"Le 2 est réservé au bilan après le dernier match en mai ou juin. Lance le 1 pour initialiser.")
assert(BRANCHE:match("^[A-Za-z0-9_]+$"),"Nom de branche incorrect.")
local uid=GetSaveUID()
assert(type(uid)=="string" and #uid>=8 and #uid<=64 and uid:match("^[%w_%-]+$"),"GetSaveUID indisponible. Vérifie Live Editor et la carrière.")
local user=GetUserSeniorTeamPlayerIDs()
assert(type(user)=="table" and next(user),"Aucun effectif contrôlé. Ouvre la carrière Manager au bureau du club.")
local fonctionPlan=type(PlayerHasDevelopementPlan)=="function" and type(PlayerSetValueInDevelopementPlan)=="function"
assert(fonctionPlan,"Fonctions de plan de développement manquantes.")
local db=assert(LE.db:GetTable("players"),"Table players indisponible.")
assert(type(db.SetRecordFieldValue)=="function","Écriture de la table players indisponible.")
local function existe(path)
    local f=io.open(path,"rb")
    if f then f:close();return true end
    return false
end
local function charger(path)
    local f=assert(io.open(path,"rb"),"Lecture impossible "..path)
    local t=f:read("*a");f:close();assert(t,"Fichier vide.");return t
end
local function sauver(path,s)
    local f=assert(io.open(path,"wb"),"Écriture impossible "..path)
    local ok=f:write(s);local ferme=f:close()
    assert(ok and ferme and charger(path)==s,"Vérification du fichier impossible "..path)
end
local racine="FCD1_"..uid.."_"..BRANCHE.."_"
local home,cloud=os.getenv("USERPROFILE"),os.getenv("OneDrive")
local can= DOSSIER~="" and {DOSSIER} or {home and home.."\\Desktop" or "",cloud and cloud.."\\Desktop" or "",home or ""}
local dir
for _,v in ipairs(can) do
    if v~="" and existe(v.."\\"..racine.."carriere.txt") then
        assert(not dir or dir==v,"Deux dossiers pour cette carrière. Précise DOSSIER dans les deux scripts.")
        dir=v
    end
end
if not dir then
    assert(not APPLIQUER,"Aucun repère pour cette carrière. Lance d'abord le 1 puis sauvegarde.")
    for _,v in ipairs(can) do
        if v~="" then
            local p=v.."\\"..racine.."carriere.txt"
            local ok=pcall(sauver,p,tostring(an))
            if ok then dir=v;break end
        end
    end
end
assert(dir,"Aucun dossier accessible. Précise DOSSIER dans les deux scripts.")
local prefix=dir.."\\"..racine
local debut=tonumber(charger(prefix.."carriere.txt"))
assert(debut and debut<=an,"Vérifie la chronologie de la carrière.")
local indice=an-debut+1
local base=prefix..an.."_depart.txt"
local dernier=prefix..(an-1).."_final.txt"
local final=prefix..an.."_final.txt"
local plan=prefix..an.."_plan.txt"
local rapport=prefix..an.."_bilan.csv"
local copie=prefix..an.."_avant.txt"
local verrou=prefix..an.."_suivi.txt"
local function clip(n,a,b) return math.max(a,math.min(n,b)) end
local function entier(n) return n and n==math.floor(n) end
local function arr(n) return math.floor(n+.5) end
local LIGUES = {[821]=true,[919]=true,[1016]=true,[1121]=true,[1251]=true,[1435]=true}
local SELECTIONS = {[1]=true,[119]=true}
-- Liste blanche du CSV de juin 2027. Ne jamais traiter une nouvelle compétition
-- comme une coupe de club sans l'avoir vérifiée.
local COUPES = {[132]=true,[135]=true,[234]=true,[313]=true,[511]=true,[514]=true,
    [630]=true,[749]=true,[861]=true,[864]=true,[925]=true,[945]=true,[950]=true,
    [1067]=true,[1226]=true,[1327]=true,[1335]=true}
local champs = {
    "finishing", "positioning", "shotpower", "longshots", "headingaccuracy",
    "volleys", "penalties", "vision", "shortpassing", "longpassing", "crossing",
    "freekickaccuracy", "curve", "dribbling", "ballcontrol", "composure",
    "reactions", "agility", "balance", "acceleration", "sprintspeed", "stamina",
    "strength", "jumping", "aggression", "interceptions", "defensiveawareness",
    "standingtackle", "slidingtackle", "gkdiving", "gkhandling", "gkkicking",
    "gkpositioning", "gkreflexes"
}

local poids={
    [0]={reactions=11,gkdiving=21,gkhandling=21,gkkicking=5,gkpositioning=21,gkreflexes=21},
    [3]={headingaccuracy=4,shortpassing=7,crossing=9,ballcontrol=7,reactions=8,acceleration=5,sprintspeed=7,stamina=8,interceptions=12,defensiveawareness=8,standingtackle=11,slidingtackle=14},
    [7]={headingaccuracy=4,shortpassing=7,crossing=9,ballcontrol=7,reactions=8,acceleration=5,sprintspeed=7,stamina=8,interceptions=12,defensiveawareness=8,standingtackle=11,slidingtackle=14},
    [5]={headingaccuracy=10,shortpassing=5,ballcontrol=4,reactions=5,sprintspeed=2,strength=10,jumping=3,aggression=7,interceptions=13,defensiveawareness=14,standingtackle=17,slidingtackle=10},
    [10]={vision=4,shortpassing=14,longpassing=10,ballcontrol=10,reactions=7,stamina=6,strength=4,aggression=5,interceptions=14,defensiveawareness=9,standingtackle=12,slidingtackle=5},
    [12]={finishing=6,positioning=8,vision=7,shortpassing=11,longpassing=5,crossing=10,dribbling=15,ballcontrol=13,reactions=7,acceleration=7,sprintspeed=6,stamina=5},
    [16]={finishing=6,positioning=8,vision=7,shortpassing=11,longpassing=5,crossing=10,dribbling=15,ballcontrol=13,reactions=7,acceleration=7,sprintspeed=6,stamina=5},
    [14]={finishing=2,positioning=6,longshots=4,vision=13,shortpassing=17,longpassing=13,dribbling=7,ballcontrol=14,reactions=8,stamina=6,interceptions=5,standingtackle=5},
    [18]={finishing=7,positioning=9,longshots=5,vision=14,shortpassing=16,longpassing=4,dribbling=13,ballcontrol=15,reactions=7,agility=3,acceleration=4,sprintspeed=3},
    [23]={finishing=10,positioning=9,longshots=4,vision=6,shortpassing=9,crossing=9,dribbling=16,ballcontrol=14,reactions=7,agility=3,acceleration=7,sprintspeed=6},
    [27]={finishing=10,positioning=9,longshots=4,vision=6,shortpassing=9,crossing=9,dribbling=16,ballcontrol=14,reactions=7,agility=3,acceleration=7,sprintspeed=6},
    [25]={finishing=18,positioning=13,shotpower=10,longshots=3,headingaccuracy=10,volleys=2,shortpassing=5,dribbling=7,ballcontrol=10,reactions=8,acceleration=4,sprintspeed=5,strength=5},
}

local function ordinal(y,m,j)
    local a=y-1
    local avant={0,31,59,90,120,151,181,212,243,273,304,334}
    local bis=(y%4==0 and (y%100~=0 or y%400==0)) and m>2
    return 365*a+math.floor(a/4)-math.floor(a/100)+math.floor(a/400)+avant[m]+(bis and 1 or 0)+j
end
local function ageAuReleve(n)
    -- Numéro ordinal de la naissance vérifié dans la carrière de 2026.
    if not n or n%1~=0 then return nil end
    local naissance=577735+n
    local y=d.year-math.floor((ordinal(d.year,d.month,d.day)-naissance)/365.2425)
    if y<d.year-60 or y>d.year-13 then return nil end
    while ordinal(y,1,1)>naissance do y=y-1 end
    while ordinal(y+1,1,1)<=naissance do y=y+1 end
    local age=d.year-y
    if naissance>ordinal(y,d.month,d.day) then age=age-1 end
    if age>=14 and age<=60 then return age end
end

local cles={}
for pos,w in pairs(poids) do
    cles[pos]={}
    local s=0
    for _,k in ipairs(champs) do if w[k] then s=s+w[k];table.insert(cles[pos],k) end end
    assert(s==100,"Pondérations invalides.")
end
local function calcul(j,x)
    local s=100*j.mod
    for _,k in ipairs(cles[j.pos]) do s=s+poids[j.pos][k]*x[k] end
    return math.floor((s+50)/100),s
end
local function val(r,k) return tonumber(db:GetRecordFieldValue(r,k)) end
local joueurs,ids={},{}
local series={"up","down","star","relais","declin","seriePot","attente","reste"}
local function phase(id)
    -- Une phase répartie sur 100 centièmes empêche une cohorte entière
    -- de subir le frein en même temps. Aucun tirage au rechargement.
    return math.floor(((id*48271+7919)%104729)*100/104729)
end
local function scan()
    local r=db:GetFirstRecord()
    while r and r>0 do
        local id=val(r,"playerid")
        if id and id>0 and val(r,"gender")==0 then
            assert(not joueurs[id],"Identifiant en double "..id)
            local j={id=id,r=r,nais=val(r,"birthdate"),pos=val(r,"preferredposition1"),o=val(r,"overallrating"),
                pot=val(r,"potential"),mod=val(r,"modifier"),x={},n=0,points=0,seen={},club=tonumber(GetTeamIdFromPlayerId(id)) or 0}
            j.age=ageAuReleve(j.nais)
            assert(entier(j.o) and j.o>=1 and j.o<=99 and entier(j.pot) and j.pot>=1 and j.pot<=99
                and entier(j.nais) and entier(j.pos) and entier(j.mod),"Identité ou note invalide "..id)
            for _,k in ipairs(champs) do
                local v=val(r,k)
                assert(entier(v) and v>=0 and v<=99,"Attribut illisible "..id.." "..k)
                j.x[k]=v
            end
            if not poids[j.pos] or calcul(j,j.x)~=j.o then j.ignore="FORMULE_NON_RECONNUE"
            elseif not j.age then j.ignore="AGE_INCONNU"
            elseif j.club<=0 or j.club==111592 or j.club==112264 or j.club>=4294967295 then j.ignore="SANS_CLUB" end
            for _,k in ipairs(series) do j[k]=0 end
            j.reste=phase(id)
            ids[#ids+1]=id;joueurs[id]=j
        end
        r=db:GetNextValidRecord()
    end
    assert(#ids>0,"Aucun joueur masculin.")
    table.sort(ids)
end
-- Format interne numérique. Vérification de l'effectif et de l'intégrité à la relecture.
local function empreinte(s)
    local a,b=1,0
    for i=1,#s do a=(a+s:byte(i))%65521;b=(b+a)%65521 end
    return string.format("%04x%04x",b,a)
end
local versionEtat="FCD1.1"
local function etat(apres)
    local t={table.concat({versionEtat,uid,BRANCHE,an,date,#ids},",")}
    for _,id in ipairs(ids) do
        local j=joueurs[id]
        local a={id,j.nais,j.pos,apres and j.cible or j.o,apres and j.pfinal or j.pot,j.mod}
        for _,k in ipairs(champs) do a[#a+1]=(apres and j.futur or j.x)[k] end
        for _,k in ipairs(series) do a[#a+1]=j[k] end
        for i,v in ipairs(a) do a[i]=math.floor(v) end
        t[#t+1]=table.concat(a,",")
    end
    local txt=table.concat(t,"\n").."\n"
    return txt.."FIN "..empreinte(txt).."\n"
end
local function historique(path,annee)
    local txt,check=charger(path):match("^(.+\n)FIN (%x+)\n$")
    assert(txt and empreinte(txt)==check,"État altéré ou incomplet "..path)
    local data,compte,nb,jour={},0,nil,nil
    local ancienFormat
    for l in txt:gmatch("[^\n]+") do
        if not nb then
            local version,a,b,y,dt,n=l:match("^([^,]+),([^,]+),([^,]+),(%d+),(%d+),(%d+)$")
            ancienFormat=version=="FCD1"
            assert(ancienFormat or version==versionEtat,"Version de relevé inconnue.")
            assert(a==uid and b==BRANCHE and tonumber(y)==annee and dt<=date,"Mauvaise carrière, date ou saison.")
            nb=tonumber(n);jour=dt
        else
            local a={}
            for v in l:gmatch("[^,]+") do a[#a+1]=tonumber(v) end
            assert(#a==6+#champs+#series and not data[a[1]],"Relevé mal formé.")
            local p={nais=a[2],pos=a[3],o=a[4],pot=a[5],mod=a[6],x={}}
            for i,k in ipairs(champs) do p.x[k]=a[6+i] end
            for i,k in ipairs(series) do p[k]=a[6+#champs+i] end
            -- La v1.0 comptait les poussées à 81 sans vérifier la performance.
            if ancienFormat and p.o==81 then p.relais=0 end
            data[a[1]]=p;compte=compte+1
        end
    end
    assert(nb and nb==compte and nb>0,"Effectif incomplet.")
    return data,jour
end
scan()
if existe(verrou) and charger(verrou)~="ANNULE" and not existe(final) then
    error("Écriture précédente interrompue. Ne sauvegarde pas. Recharge la copie et vérifie le fichier de suivi.")
end
if existe(final) then
    local ancien,dt=historique(final,an)
    local ecarts,absents=0,0
    for id in pairs(ancien) do if not joueurs[id] then absents=absents+1 end end
    for _,id in ipairs(ids) do
        local j,p=joueurs[id],ancien[id]
        if not p or p.nais~=j.nais or p.o~=j.o or p.pot~=j.pot then ecarts=ecarts+1
        else for _,k in ipairs(champs) do if j.x[k]~=p.x[k] then ecarts=ecarts+1;break end end end
    end
    return message("Bilan déjà appliqué le "..dt..". Aucun second calcul.\n"..ecarts.." fiche(s) différentes et "..absents.." absente(s).\n"..(dt==date and "Contrôle du même jour." or "La date a changé. Des évolutions sont possibles.").."\n"..dir)
end
local source=indice==1 and base or dernier
if not existe(source) then
    assert(indice==1 and not APPLIQUER,"Relevé antérieur introuvable. Restaure le dossier de cette carrière.")
    sauver(base,etat(false))
    if not fin then return message("Initialisation réussie. "..#ids.." joueurs relevés. Aucun attribut modifié.\nSauvegarde maintenant la carrière puis joue normalement. Après le dernier match, relance le 1 en mai ou juin avant le passage de saison.\n"..dir) end
end
local anciens,dt=historique(source,indice==1 and an or an-1)
if not fin then return message("Suivi actif pour "..(an-1).."/"..an..". Aucun changement.\nRelance le 1 après le dernier match en mai ou juin.\n"..dir) end
local tardif=indice==1 and tonumber(dt:sub(5,6))<=6
local nb75=0
for _,id in ipairs(ids) do
    local j,p=joueurs[id],anciens[id]
    if not p or p.nais~=j.nais or p.pos~=j.pos or p.mod~=j.mod or not poids[p.pos] or calcul(p,p.x)~=p.o then
        j.nouveau=true
        p={o=j.o,pot=j.pot,x=j.x}
    else
        for _,k in ipairs(series) do j[k]=p[k] end
    end
    j.base=p;j.y=math.min(95,p.o)
    if j.y==75 then nb75=nb75+1 end
end
anciens=nil
local avant=etat(false)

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

local bas={F=1,E=76,D=82,C=86,B=89,A=92}
local haut={F=75,E=81,D=85,C=88,B=91,A=95}
local seuil={F=70,E=80,D=88,C=94,B=97}
local perte={F=-1,E=30,D=45,C=60,B=75}
local interne={F=70,E=65,D=72,C=80,B=87}
local duree={F=25,E=50,D=50,C=50,B=75}
local function rang(y) return y>=92 and "A" or y>=89 and "B" or y>=86 and "C" or y>=82 and "D" or y>=76 and "E" or "F" end
-- Cibles de calibration pour une base de 19 343 joueurs. Les quotas restent indépendants.
local cibles={D=210,C=47,B=16}
local arrivee={E="D",D="C",C="B"}
local assouplissement={E=6,D=6,C=5}
local seuilEff={F=seuil.F,B=seuil.B}
local function calculerSeuils()
    local n={}
    for _,id in ipairs(ids) do
        local r=rang(joueurs[id].y)
        n[r]=(n[r] or 0)+1
    end
    local echelle=#ids/19343
    for r,dest in pairs(arrivee) do
        local cible=cibles[dest]*echelle
        local manque=clip((cible-(n[dest] or 0))/cible,0,.5)/.5
        seuilEff[r]=seuil[r]-assouplissement[r]*manque
    end
end
local function souhait(j)
    local y,o=j.y,j.o
    local r=rang(y)
    local f,h=bas[r],haut[r]
    j.prio=j.score or 0
    j.signal="PAUSE"
    if j.ignore then j.relais=0;j.signal=j.ignore;return j.o end
    if j.nouveau or j.anomalie or j.transfert or (j.n>=5 and not j.score) then
        j.signal=j.nouveau and "NOUVEAU_OU_RECONVERSION" or (j.transfert and "PLUSIEURS_CLUBS" or "DONNEES_INCOMPLETES")
        j.relais=0
        j.signalPot="PAUSE"
        return clip(o,f,h)
    end
    local complet=j.n>=25
    local part=j.n>=5 and not complet
    local s=j.score or 0
    local bon,mauvais,gris=false,false,false
    if r=="A" then
        if complet then
            local place=j.rang[2]
            bon=y<95 and place<=95-y
            mauvais=(y==92 and s<85) or (y==93 and s<95) or (y==94 and place>10) or (y==95 and place>5)
            j.star=bon and j.star+1 or 0
        end
    else
        bon=s>=seuilEff[r] and (complet or (j.n>=10 and r~="B"))
        mauvais=complet and s<=perte[r]
        gris=complet and r~="F" and ((s<seuilEff[r] and s>=seuilEff[r]-2) or (s>perte[r] and s<=perte[r]+2))
    end
    if bon then
        j.signal=complet and "HAUTE" or "HAUTE_PARTIELLE";j.down=0
        if r~="A" and (r~="F" or y==75) then j.up=math.min(100,j.up+math.min(j.n,25)) end
    elseif mauvais then
        j.signal="BASSE";j.down=j.down+1;j.up=0
    elseif gris then j.signal="GRIS"
    elseif complet then j.signal="NEUTRE";j.up=0;j.down=0 end
    if r=="F" and y<75 then j.up=0 end
    local x
    if complet then
        if r=="A" then x=y
        elseif r=="F" then x=bon and math.max(y+1,o) or o
        elseif mauvais then x=math.min(o,y-1)
        elseif bon then x=math.max(y+1,o)
        else
            x=clip(o,y-1,y+1)
            if s>=interne[r] and y<h then x=y+1 end
        end
    elseif part then
        local gain=(bon and j.n>=15) and 2 or ((s>=55 or y<75) and 1 or 0)
        x=math.min(o,y+gain)
        if bon then x=math.max(x,y) end
    else
        local gain=(r=="F" or r=="E" or r=="D") and 1 or 0
        if y<65 and j.age<=20 and j.base.pot>=76 then gain=2 end
        if y>=65 and y<75 and j.base.pot<80 and o>y then
            -- Fraction déterministe pour ne pas rejouer une loterie au rechargement.
            local frein=.25+clip((nb75-500)/300,0,1)*(.17+.32*(y-65)/9)
            j.reste=j.reste+arr(100*(1-frein))
            gain=math.floor(j.reste/100);j.reste=j.reste%100
        end
        x=math.min(o,y+gain)
    end
    -- À 81, une saison de 5 à 24 matchs doit dépasser le seuil bas de E.
    -- Une poussée invalide interrompt le relais, sans infliger de saison basse.
    local direct=r=="F" or j.n<5
    local candidat=not complet and (r=="F" or r=="E") and y==h and o>y
        and (direct or s>perte.E)
    j.relais=candidat and math.min(9,j.relais+1) or 0
    local vieux=j.age>=32 and j.n<5 and r~="F" and (y==f or r=="A") and o<y
    j.declin=vieux and j.declin+1 or 0
    if mauvais and j.down>=2 or j.declin>=2 then
        if j.declin>=2 then j.signal="DECLIN_FC_CONFIRME" end
        return r=="A" and y-1 or f-1
    end
    if r=="A" then return bon and j.star>=2 and math.min(95,y+1) or y end
    if bon and j.up>=duree[r] then
        if r=="F" then return clip(x,76,81) end
        if r=="B" then return 92 end
        return clip(x,h+(s>=99 and complet and 2 or 1),h+3)
    end
    if candidat and (direct or j.relais>=2) then
        j.signal="RELAIS_FC"
        j.prio=clip(j.base.pot-y,0,25)+.1*math.min(9,j.attente)+.05*s
        return h+1
    end
    return clip(x,f,h)
end
calculerSeuils()
for _,id in ipairs(ids) do
    local j=joueurs[id]
    j.cible=souhait(j)
    if j.ignore then j.y=j.o end
    j.demande=j.cible
end
-- E, D, C par tranche. Quotas cumulatifs à partir de 89.
-- Mêmes marges initiales que dans l'essai ETAGE_4. Les joueurs en place ont priorité.
local limites={{89,23,17},{90,9,9},{91,5,5},{92,4,3},{93,2,2},{94,1,1},{95,1,1},{86,72,60},{82,268,220},{76,1630,1481}}
local function quota(z)
    local k=z[1]
    local capacite=arr(z[2]+(z[3]-z[2])*clip((indice-5)/5,0,1))
    local occupes,demande=0,{}
    for _,id in ipairs(ids) do
        local j=joueurs[id]
        if j.cible>=k and (k>=89 or j.cible<=haut[rang(k)]) then
            if j.y>=k then occupes=occupes+1 else demande[#demande+1]=j end
        end
    end
    table.sort(demande,function(a,b)
        if a.prio~=b.prio then return a.prio>b.prio end
        if a.attente~=b.attente then return a.attente>b.attente end
        -- Départage stable, tournant à chaque saison, sans incidence sur les seuils.
        return ((a.id*65537+an*7901)%2147483647)<((b.id*65537+an*7901)%2147483647)
    end)
    for i,j in ipairs(demande) do
        if i+occupes>capacite then j.cible=k-1;j.bloque=k end
    end
end
for _,z in ipairs(limites) do quota(z) end
local function potentiel(j)
    if j.ignore then return j.pot end
    local p,avant=j.pot,j.base.pot
    local sig=j.signalPot
    local delta=0
    if sig=="REVELATION" then delta=2;j.seriePot=0
    elseif sig=="HAUT" then j.seriePot=math.max(0,j.seriePot)+1
    elseif sig=="BAS" then j.seriePot=math.min(0,j.seriePot)-1
    elseif sig=="NEUTRE" then j.seriePot=0 end
    if math.abs(j.seriePot)>=2 then delta=j.seriePot>0 and 1 or -1;j.seriePot=0 end
    if delta>0 then p=p+math.max(0,delta-math.max(0,p-avant))
    elseif delta<0 then p=p+math.min(0,delta-math.min(0,p-avant)) end
    return clip(p,j.cible,95)
end
local physique={acceleration=true,sprintspeed=true,strength=true,stamina=true,agility=true,jumping=true}
local function attributs(j)
    if j.o==j.cible then return j.x end
    local x={}
    for _,k in ipairs(champs) do x[k]=j.x[k] end
    local sens=j.cible>j.o and 1 or -1
    local y,brut=calcul(j,x)
    while y~=j.cible do
        local besoin=sens>0 and j.cible*100-50-brut or brut-j.cible*100-49
        local best,cle=nil,nil
        for _,k in ipairs(cles[j.pos]) do
            local w=poids[j.pos][k]
            local delta=math.abs(x[k]-j.x[k])
            local ecart=sens*(j.base.x[k]-x[k])
            local score
            if x[k]+sens>=1 and x[k]+sens<=99 then
                score=w/(1+delta)
                if sens<0 and ecart>0 then score=10000+w*ecart/(1+delta)
                elseif sens>0 and not physique[k] and delta<2 and j.n>=25 then score=1000+score+(ecart>0 and 10 or 0)
                elseif ecart>0 then score=500+w*ecart/(1+delta)
                elseif sens>0 and physique[k] and j.age>=30 then score=score*.15 end
                score=score-.4*math.max(0,w-besoin)
                if not best or score>best then best=score;cle=k end
            end
        end
        assert(cle,"Cible impossible pour "..j.id)
        x[cle]=x[cle]+sens
        y,brut=calcul(j,x)
    end
    return x
end
local hausses,baisses,hpot,bpot,total,exclus=0,0,0,0,0,0
local edits={}
for _,id in ipairs(ids) do
    local j=joueurs[id]
    if rang(j.y)~=rang(j.cible) or (j.y>=92 and j.y~=j.cible) then
        j.up=0;j.down=0;j.star=0;j.relais=0;j.declin=0;j.reste=phase(id)
    end
    j.attente=j.bloque and math.min(99,j.attente+1) or 0
    j.pfinal=potentiel(j)
    j.futur=attributs(j)
    if not j.ignore then
        assert(j.cible<=95 and j.pfinal>=j.cible and j.pfinal<=95 and calcul(j,j.futur)==j.cible,"Contrôle de cible "..id)
    else exclus=exclus+1 end
    if j.cible>j.o then hausses=hausses+1 elseif j.cible<j.o then baisses=baisses+1 end
    if j.pfinal>j.pot then hpot=hpot+1 elseif j.pfinal<j.pot then bpot=bpot+1 end
    if j.cible~=j.o or j.pfinal~=j.pot then
        j.edit={}
        local function ajout(k,v,w)
            if v~=w then j.edit[#j.edit+1]={k,v,w} end
        end
        if j.pfinal>j.pot then ajout("potential",j.pot,j.pfinal) end
        for _,k in ipairs(champs) do ajout(k,j.x[k],j.futur[k]) end
        ajout("overallrating",j.o,j.cible)
        if j.pfinal<j.pot then ajout("potential",j.pot,j.pfinal) end
        edits[#edits+1]=j;total=total+#j.edit
    end
end

local prog,reg=0,0
for _,id in ipairs(ids) do
    local j=joueurs[id]
    if j.cible>j.base.o then prog=prog+1 elseif j.cible<j.base.o then reg=reg+1 end
end
local resume=string.format("%d joueurs à modifier, %d champs.\nOVR sur la saison  +%d / -%d joueurs\nCorrection de FC  +%d / -%d joueurs\nPOT  +%d / -%d joueurs\n%d références sportives, %d fiches exclues.",#edits,total,prog,reg,hausses,baisses,hpot,bpot,#refs,exclus)
resume=resume..string.format("\nSeuils de promotion  E %.1f · D %.1f · C %.1f · B %.1f",seuilEff.E,seuilEff.D,seuilEff.C,seuilEff.B)
local function nom(id)
    local ok,s=pcall(GetPlayerName,id)
    if not ok or type(s)~="string" then return '""' end
    s=s:gsub("[\r\n]"," ")
    if s:match("^%s*[=+@%-]") then s="'"..s end
    return '"'..s:gsub('"','""')..'"'
end
local function ligneJ(j,avecNom)
    local modifications={}
    for _,e in ipairs(j.edit or {}) do modifications[#modifications+1]=e[1].." "..e[2]..">"..e[3] end
    local t={j.id,avecNom and nom(j.id) or "",j.club,j.pos,j.age or "",j.n,j.points,
        j.score and string.format("%.3f",j.score):gsub("%.",",") or "",j.base.o,j.o,j.cible,j.cible-j.o,
        j.cible-j.base.o,rang(j.base.o),rang(j.cible),j.signal,j.up,j.down,j.bloque or "",j.base.pot,
        j.pot,j.pfinal,j.pfinal-j.pot,j.signalPot or "PAUSE",j.seriePot,table.concat(modifications," | ")}
    return table.concat(t,";")
end
local function export(avecNom)
    local t={"playerid;nom;club_id;poste;age;matchs_club;points_x10;score;OVR_depart;OVR_FC;OVR_final;correction_OVR;variation_saison;rang_depart;rang_final;signal_OVR;credits_25;serie_basse;quota_bloquant;POT_depart;POT_FC;POT_final;correction_POT;signal_POT;serie_POT;champs_modifies"}
    for _,id in ipairs(ids) do t[#t+1]=ligneJ(joueurs[id],avecNom) end
    return "\239\187\191"..table.concat(t,"\r\n").."\r\n"
end
-- La seconde exécution recalcule le plan. Aucun champ n'est lu depuis le CSV.
local apres=etat(true)
local projet=table.concat({versionEtat,uid,BRANCHE,date,empreinte(avant),empreinte(apres),empreinte(export(false)),total},"|")
if not APPLIQUER then
    sauver(rapport,export(true))
    sauver(plan,projet)
    return message("Aperçu seulement.\n"..resume..(tardif and "\nDémarrage en cours de saison. Le premier relevé sert de base." or "").."\nSauvegarde dans un autre emplacement puis lance le 2 à la même date si le bilan te convient.\n"..rapport)
end
assert(existe(plan) and charger(plan)==projet,"Aperçu absent ou périmé. Relance le 1 à cette date et consulte son bilan.")
-- Contrôles avant toute écriture de joueur. La référence du record n'est jamais conservée sur disque.
local function ident(j)
    assert(val(j.r,"playerid")==j.id and val(j.r,"birthdate")==j.nais and val(j.r,"gender")==0 and
        val(j.r,"preferredposition1")==j.pos and val(j.r,"modifier")==j.mod,"Fiche différente "..j.id)
end
local function verifier(j,apresModif)
    ident(j)
    assert(val(j.r,"overallrating")==(apresModif and j.cible or j.o) and val(j.r,"potential")==(apresModif and j.pfinal or j.pot),
        "Écart OVR ou POT "..j.id)
    local x=apresModif and j.futur or j.x
    for _,k in ipairs(champs) do assert(val(j.r,k)==x[k],"Écart "..j.id.." "..k) end
end
for _,j in ipairs(edits) do
    verifier(j,false)
    local senior=user[j.id] or user[tostring(j.id)]
    if senior and j.o~=j.cible then
        local has=PlayerHasDevelopementPlan(j.id)
        assert(type(has)=="boolean","Plan de développement illisible "..j.id)
        j.plan=has
    end
end
sauver(copie,avant)
sauver(verrou,"EN_COURS "..projet)
local journal={}
local function modifier(j,e,v)
    local ok=db:SetRecordFieldValue(j.r,e[1],v)
    assert(ok~=false,"Écriture refusée "..j.id.." "..e[1])
    if j.plan and e[1]~="potential" then
        assert(PlayerSetValueInDevelopementPlan(j.id,e[1],v)~=false,"Plan refusé "..j.id.." "..e[1])
    end
    assert(val(j.r,e[1])==v,"Valeur non retenue "..j.id.." "..e[1])
end
local ok,err=pcall(function()
    for _,j in ipairs(edits) do
        ident(j)
        for _,e in ipairs(j.edit) do
            assert(val(j.r,e[1])==e[2],"La fiche a changé en cours de calcul "..j.id)
            journal[#journal+1]={j,e}
            modifier(j,e,e[3])
        end
    end
    for _,j in ipairs(edits) do verifier(j,true) end
    sauver(final,apres)
end)
if not ok then
    local annule=true
    for i=#journal,1,-1 do
        local j,e=journal[i][1],journal[i][2]
        local ret=pcall(function() ident(j);modifier(j,e,e[2]) end)
        if not ret then annule=false end
    end
    for _,j in ipairs(edits) do if not pcall(verifier,j,false) then annule=false end end
    if annule and not existe(final) then pcall(sauver,verrou,"ANNULE") end
    error("Échec. Ne sauvegarde pas, recharge la copie. Retour en mémoire "..(annule and "contrôlé dans players" or "incomplet")..".\n"..tostring(err))
end
pcall(sauver,verrou,"TERMINE "..projet)
message("Application contrôlée en mémoire.\n"..resume.."\nSauvegarde sur un nouvel emplacement maintenant, recharge et relance le 1 le même jour pour contrôler la persistance.\n"..dir)
end
local succes,raison=pcall(main)
if not succes then message("Arrêt du script.\n"..tostring(raison)) end
