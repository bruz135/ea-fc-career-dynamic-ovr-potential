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

