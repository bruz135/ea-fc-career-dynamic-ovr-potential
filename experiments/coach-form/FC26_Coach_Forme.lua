-- FC 26 / Live Editor · Coach Forme V2 · carrière masculine hors ligne.
-- Conseils en CSV uniquement. Aucune modification du jeu, de l'IA ou des postes.
-- 1. Donner un nom différent à chaque simulation dans BRANCHE. Lancer une fois.
-- 2. Après 1 à 5 matchs du club étudié, mettre dans PRECEDENT le chemin du premier
--    CSV de la même saison et de la même carrière. Relancer pour comparer.
--    Ne pas réenregistrer le CSV dans Excel. Actualiser le point de départ au fil du temps.
-- 3. Facultatif, mettre dans MINUTES les minutes totales connues SUR CET INTERVALLE.
--    Vider MINUTES à chaque nouvel intervalle. Sinon chaque apparition pèse un demi-match.
--    Les données cumulées ne distinguent ni le poste joué ni les titularisations.
-- Le signal est une approximation sur l'intervalle entier, arrondie au dixième.
-- La page HTML utilise des durées de jeu simulées et des notes par match.
-- Le Lua utilise le poste principal, sans ajustement de ligue et sans fatigue.
-- La suggestion d'entrée concerne un joueur de champ à tester. Aucun temps de jeu garanti.
-- Ne pas déduire une absence réelle d'une compétition qui ne remonte pas de statistiques.
local BRANCHE = "A"
local PRECEDENT = "" -- ex. [[D:\Exports\FC26_Coach_Forme_A_2027-03-01.csv]]
local MINUTES = {} -- ex. {[78012]=75} si les 75 minutes ont été vérifiées
local DOSSIER = "" -- ex. [[D:\FC26]]
-- Renseigner une tactique connue par club pour remplacer l'essai automatique.
-- Codes G 0, DD 3, DC 5, DG 7, MDC 10, MD 12, MC 14, MG 16, MOC 18, AD 23, BU 25, AG 27.
local TACTIQUES = {
    -- [243]={0,3,5,5,7,14,10,14,23,25,27}, -- 4-3-3 si souhaité pour le Real
    -- [9]={0,3,5,5,7,10,10,12,18,16,25},
}
local REPLI={0,3,5,5,7,10,10,12,18,16,25} -- 4-2-3-1 large, uniquement scénario
local INDISPONIBLES = {} -- ex. [id du joueur]=true à l'intérieur des accolades
local COUT_VOISIN=1
local COUT_LOINTAIN=5
require 'imports/other/helpers'
assert(IsInCM(),"Ouvrir une carrière hors ligne.")
local d=GetCurrentDate()
local date=string.format("%04d-%02d-%02d",d.year,d.month,d.day)
local nom={[0]="G",[3]="DD",[5]="DC",[7]="DG",[10]="MDC",[12]="MD",[14]="MC",[16]="MG",[18]="MOC",[23]="AD",[25]="BU",[27]="AG"}
local roles={0,3,5,7,10,12,14,16,18,23,25,27}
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
local function lire(fn,...)
    if type(fn)=="function" then local ok,x=pcall(fn,...) if ok then return x end end
    return nil
end
local function log(s) LOGGER:LogInfo("[COACH] "..s) end
local function message(s)
    log(s)
    if type(MessageBox)=="function" then MessageBox("Coach virtuel",s) end
end
local function nouveau(nomF,ext)
    local home,cloud=os.getenv("USERPROFILE"),os.getenv("OneDrive")
    for _,dir in ipairs({DOSSIER,home and home.."\\Desktop" or "",cloud and cloud.."\\Desktop" or "",home or ""}) do
        if dir~="" then
            for n=0,999 do
                local path=dir.."\\"..nomF.."_"..date..(n==0 and "" or "_"..n)..ext
                local h=io.open(path,"rb")
                if h then h:close()
                else
                    local f=io.open(path,"wb")
                    if f then return f,path end
                    break
                end
            end
        end
    end
    error("Dossier introuvable. Renseigner DOSSIER.")
end
local function ligne(f,...)
    local bits={}
    for i=1,select("#",...) do
        local x=select(i,...)
        if type(x)=="number" then bits[i]=x%1==0 and tostring(math.floor(x)) or string.format("%.4f",x):gsub("%.",",")
        elseif x==nil then bits[i]=""
        else
            local t=tostring(x):gsub("[\r\n]"," ")
            if t:match("^%s*[=+@%-]") then t="'"..t end
            bits[i]='"'..t:gsub('"','""')..'"'
        end
    end
    assert(f:write(table.concat(bits,";"),"\r\n"))
end
local db=assert(LE.db:GetTable("players"),"Table players indisponible.")
local function champ(r,k) return tonumber(lire(db.GetRecordFieldValue,db,r,k)) end
local function ligues()
    -- Facultatif. Ne pas confondre leagueid de la base et compobjid des statistiques.
    local res={}
    local ok=pcall(function()
        local l=assert(LE.db:GetTable("leagueteamlinks"))
        local rec=l:GetFirstRecord()
        while rec and rec>0 do
            local id=tonumber(l:GetRecordFieldValue(rec,"teamid"))
            local lig=tonumber(l:GetRecordFieldValue(rec,"leagueid"))
            if id and lig and id>0 and lig>0 then
                if res[id] and res[id]~=lig then res[id]="MULTIPLE" else res[id]=lig end
            end
            rec=l:GetNextValidRecord()
        end
    end)
    if ok then return res end
    return {}
end
-- Roles latéralisés d'une formation ramenés aux 12 familles calibrées.
local canon={[1]=3,[2]=3,[4]=5,[6]=5,[8]=7,[9]=10,[11]=10,[13]=14,[15]=14,[17]=18,[19]=18,[20]=25,[21]=25,[22]=25,[24]=25,[26]=25}
local function forme(v)
    local tab,g={},0
    for i=1,11 do
        local k=v[i]
        if k==nil then return nil end
        tab[i]=canon[k] or k
        if not nom[tab[i]] then return nil end
        if tab[i]==0 then g=g+1 end
    end
    if g==1 then return tab end
end
local function schema(tab)
    local s={}
    for i,p in ipairs(tab) do s[i]=nom[p] end
    return table.concat(s," ")
end
-- Fonctions facultatives. Une table absente ou ambiguë ne donne pas de système certain.
local function relever(nomtable,feuille)
    local out={}
    local ok=pcall(function()
        local t=assert(LE.db:GetTable(nomtable))
        local r=t:GetFirstRecord()
        while r and r>0 do
            local id=tonumber(t:GetRecordFieldValue(r,"teamid"))
            if id and id>0 then
                local vals={}
                for i=1,11 do
                    local k=(feuille and "playerid" or "position")..(i-1)
                    vals[i]=tonumber(t:GetRecordFieldValue(r,k))
                end
                if not feuille then vals=forme(vals) end
                if vals and #vals==11 then
                    local a=out[id]
                    if not a then out[id]={data=vals}
                    elseif table.concat(a.data,",")~=table.concat(vals,",") then a.multiple=true end
                end
            end
            r=t:GetNextValidRecord()
        end
    end)
    if not ok then return {} end
    return out
end
local lg=ligues()
local tactSources={}
for _,k in ipairs({"cm_default_mentalities","default_mentalities","formations"}) do
    tactSources[#tactSources+1]={nom=k,rows=relever(k,false)}
end
local feuilles={}
for _,k in ipairs({"cm_teamsheets","teamsheets","default_teamsheets"}) do
    feuilles[#feuilles+1]={nom=k,rows=relever(k,true)}
end
local function choisir(tables,club)
    for _,t in ipairs(tables) do
        local x=t.rows[club]
        if x and not x.multiple then return x.data,t.nom end
    end
end
local attrs={}
for _,w in pairs(poids) do for k in pairs(w) do attrs[k]=true end end
local joueurs,clubs,ids={},{},{}
local function lireJoueur(r,id)
    local p=champ(r,"preferredposition1")
    local club=tonumber(lire(GetTeamIdFromPlayerId,id))
    local j={id=id,naiss=champ(r,"birthdate"),club=club,ovr=champ(r,"overallrating"),p=p,
        joueur=lire(GetPlayerName,id) or tostring(id),decl={},scores={},etat="OK"}
    if nom[p] then j.decl[p]=true end
    local lis={nom[p] or "?"}
    for n=2,7 do
        local x=champ(r,"preferredposition"..n)
        if x and x>0 and nom[x] and not j.decl[x] then j.decl[x]=true;lis[#lis+1]=nom[x] end
    end
    j.postes=table.concat(lis,"/")
    local mod=champ(r,"modifier")
    if not nom[p] or not mod or not j.ovr then j.etat="FICHE_INCOMPLETE";return j end
    local a={}
    for k in pairs(attrs) do
        local v=champ(r,k)
        if v==nil or v<0 or v>99 then j.etat="ATTRIBUT_INVALIDE";return j end
        a[k]=v
    end
    for _,role in ipairs(roles) do
        if (role==0)==(p==0) then
            local total=0
            for k,w in pairs(poids[role]) do total=total+w*a[k] end
            j.scores[role]=math.floor((total+50)/100)+mod
        end
    end
    if j.scores[p]~=j.ovr then j.etat="OVR_A_VERIFIER"
    elseif INDISPONIBLES[id] then j.etat="INDISPONIBLE"
    elseif not club or club<=0 or club==111592 or club==112264 then j.etat="HORS_CLUB" end
    return j
end
local r=db:GetFirstRecord()
while r and r>0 do
    local id=champ(r,"playerid")
    if id and id>0 and champ(r,"gender")==0 then
        if joueurs[id] then joueurs[id].etat="DOUBLON"
        else joueurs[id]=lireJoueur(r,id);ids[#ids+1]=id end
    end
    r=db:GetNextValidRecord()
end
assert(#ids>0,"Aucun joueur masculin.")
table.sort(ids)
for _,id in ipairs(ids) do
    local j=joueurs[id]
    if j.club and j.club>0 then
        local c=clubs[j.club]
        if not c then c={nom=lire(GetTeamName,j.club) or "",groupe={}};clubs[j.club]=c end
        if j.etat=="OK" then c.groupe[#c.groupe+1]=j end
    end
end
local LIGUES = {[821]=true,[919]=true,[1016]=true,[1121]=true,[1251]=true,[1435]=true}
local SELECTIONS = {[1]=true,[119]=true}
-- Liste blanche du CSV de juin 2027. Ne jamais traiter une nouvelle compétition
-- comme une coupe de club sans l'avoir vérifiée.
local COUPES = {[132]=true,[135]=true,[234]=true,[313]=true,[511]=true,[514]=true,
    [630]=true,[749]=true,[861]=true,[864]=true,[925]=true,[945]=true,[950]=true,
    [1067]=true,[1226]=true,[1327]=true,[1335]=true}
-- Deux relevés de la même branche. Ne jamais importer une saison simulée.
local jour=d.year*10000+d.month*100+d.day
local function saison(v)
    return math.floor(v/10000)+(math.floor(v/100)%100>=7 and 1 or 0)
end
local function jourCivil(v)
    local y,m,j=math.floor(v/10000),math.floor(v/100)%100,v%100
    if m<3 then m=m+12;y=y-1 end
    return 365*y+math.floor(y/4)-math.floor(y/100)+math.floor(y/400)+math.floor((153*(m-3)+2)/5)+j
end
assert(BRANCHE:match("^[%w_]+$"),"BRANCHE doit être courte, avec lettres, chiffres ou _")
local avant={}
if PRECEDENT~="" then
    local file=assert(io.open(PRECEDENT,"rb"),"CSV précédent introuvable.")
    local ok,msg=pcall(function()
        local h=file:read("*l") or ""
        assert(h:find('"coach_v";"jour";"playerid";"birthdate";"club_id";"apparitions";"points_x10";"branche";"effectif";',1,true),"Choisir un export original Coach Forme.")
        local n,taille,premier=0,nil,nil
        for row in file:lines() do
            local dt,id,na,club,app,pt,tag,total=row:match('^2;(%d+);(%d+);(%d+);(%d+);(%-?%d+);(%-?%d+);"([%w_]+)";(%d+);')
            assert(dt and tag==BRANCHE,"Ligne illisible ou branche différente.")
            id,dt,total=tonumber(id),tonumber(dt),tonumber(total)
            assert(dt<jour and saison(dt)==saison(jour) and jourCivil(jour)-jourCivil(dt)<=45,
                "Relevé antérieur requis, de la même saison juillet-juin et datant de 45 jours au plus.")
            assert((not premier or dt==premier) and not avant[id] and (not taille or taille==total),"Relevé incohérent.")
            premier,taille=dt,total
            avant[id]={na=tonumber(na),club=tonumber(club),app=tonumber(app),pts=tonumber(pt)}
            n=n+1
        end
        assert(n>0 and taille==n,"Export incomplet.")
    end)
    file:close()
    assert(ok,msg)
end
local reference={[0]=6.49,[5]=6.15,[3]=6.19,[7]=6.19,[14]=6.29,[10]=6.20,[18]=6.56,[25]=6.87,
                 [23]=6.68,[27]=6.68,[12]=6.38,[16]=6.38}
for _,j in pairs(joueurs) do
    j.app,j.pts,j.b10,j.vus=0,0,0,{}
end
local stats=lire(GetPlayersStats)
if type(stats)=="table" then
    for _,v in ipairs(stats) do
        local j=joueurs[tonumber(v.playerid)]
        local eq,k,n,s=tonumber(v.teamid),tonumber(v.compobjid),tonumber(v.app),tonumber(v.avg)
        if j and clubs[j.club] and eq==j.club and not SELECTIONS[k] then
            if LIGUES[k] or COUPES[k] then
                if j.vus[k] or not n or n<0 or n%1~=0 or (n>0 and (not s or s%1~=0 or s<=0 or s>100*n)) then
                    j.erreur=true
                else
                    j.vus[k]=true
                    j.app=j.app+n;j.pts=j.pts+(n>0 and s or 0)
                    if n>0 then clubs[j.club].observe=true end
                end
            elseif n and n>0 then j.erreur=true end
        end
    end
end
for _,j in pairs(joueurs) do
    local c=clubs[j.club]
    local a=avant[j.id]
    if j.erreur or not c or not c.observe or not j.naiss or j.naiss<=0 then
        j.app=-1;j.pts=-1;j.info=j.erreur and "STATS_AMBIGUES" or "SANS_DONNEES"
    elseif not a then j.info="PREMIER_RELEVE"
    elseif a.club~=j.club or a.na~=j.naiss or a.app<0 then j.info="NON_COMPARABLE"
    else
        local n,pts=j.app-a.app,j.pts-a.pts
        if n<0 or (n==0 and pts~=0) or (n>0 and (pts<=0 or pts>100*n)) then
            j.info="ECART_INVALIDE"
        else
            j.n=n;j.dp=pts
            c.maxapp=math.max(c.maxapp or 0,n)
            c.sommeapp=(c.sommeapp or 0)+n
        end
    end
end
local actifs=0
for _,j in pairs(joueurs) do
    local c=clubs[j.club]
    if j.n and reference[j.p] then
        -- Le nombre de matchs du club n'est pas directement fourni. Refuser les fenêtres manifestement trop longues.
        if c.maxapp>5 or c.sommeapp>85 then j.info="INTERVALLE_TROP_LONG"
        elseif c.sommeapp<11 then j.info="INTERVALLE_INCOMPLET"
        elseif j.n==0 then j.info="AUCUNE_APPARITION";j.recent=0
        else
            j.recent=j.n
            j.note=j.dp/(10*j.n)
            local m=MINUTES[j.id]
            assert(not m or (type(m)=="number" and m>0 and m<=90*j.n),"Total de minutes invalide pour "..j.id)
            j.info=m and "MINUTES_SAISIES" or "POIDS_ESTIME"
            j.poids=(m or 45*j.n)/90
            local ecart=math.max(-1.8,math.min(1.8,j.note-reference[j.p]))
            local x=math.max(-4,math.min(4,4*ecart*j.poids/(2+j.poids)))
            j.b10=x<0 and math.ceil(10*x-.5) or math.floor(10*x+.5)
            actifs=actifs+1
        end
    end
end

-- La polyvalence est interne au calcul. Aucun champ de poste n'est changé.
local proches={}
local function lier(a,b,cout)
    proches[a*100+b]=cout;proches[b*100+a]=cout
end
lier(27,16,0);lier(23,12,0)
for _,liste in ipairs({{3,7,5},{5,10},{10,14},{14,18},{14,12,16},{18,12,16,27,23,25},{7,16},{3,12}}) do
    for a=1,#liste do for b=a+1,#liste do
        local x,y=liste[a],liste[b]
        if not proches[x*100+y] then lier(x,y,COUT_VOISIN) end
    end end
end
local function cout(j,p)
    if not j.scores[p] then return 999 end
    local c=COUT_LOINTAIN
    for base in pairs(j.decl) do
        if base==p then return 0 end
        c=math.min(c,proches[base*100+p] or COUT_LOINTAIN)
    end
    return c
end
-- Affectation de coût minimal. Première priorité au total pondéré, puis à la familiarité.
local function optimiser(a,n,ban)
    local u,v,occ,prev={},{},{},{}
    for i=0,11 do u[i]=0 end
    for j=0,n do v[j]=0;occ[j]=0 end
    for i=1,11 do
        occ[0]=i
        local j0,min,vu=0,{},{}
        for j=1,n do min[j]=math.huge end
        repeat
            vu[j0]=true
            local i0=occ[j0]
            local delta,j1=math.huge,nil
            for j=1,n do
                if not vu[j] and j~=ban then
                    local cur=a[i0][j]-u[i0]-v[j]
                    if cur<min[j] then min[j]=cur;prev[j]=j0 end
                    if min[j]<delta then delta=min[j];j1=j end
                end
            end
            if not j1 then return nil end
            for j=0,n do
                if vu[j] then u[occ[j]]=u[occ[j]]+delta;v[j]=v[j]-delta
                else min[j]=min[j]-delta end
            end
            j0=j1
        until occ[j0]==0
        repeat
            local j1=prev[j0]
            occ[j0]=occ[j1];j0=j1
        until j0==0
    end
    local xi={}
    for j=1,n do
        if occ[j]>0 then
            if a[occ[j]][j]>=1000000 then return nil end
            xi[occ[j]]=j
        end
    end
    return xi
end
local nc,baseLues=0,0
for id,c in pairs(clubs) do
    local groupe=c.groupe
    local tact,source=choisir(tactSources,id)
    if TACTIQUES[id] then tact=assert(forme(TACTIQUES[id]),"Tactique invalide");source="MANUELLE" end
    local sheet,snom=choisir(feuilles,id)
    if sheet then
        local selection,ok={},true
        for i=1,11 do
            local j=joueurs[sheet[i]]
            if not j or j.club~=id or selection[sheet[i]] then ok=false;break end
            selection[sheet[i]]=true
        end
        if ok then
            c.feuille=snom
            for pid in pairs(selection) do joueurs[pid].dans_feuille="OUI" end
        end
    end
    if #groupe>=11 then
        if tact then baseLues=baseLues+1 else tact=assert(forme(REPLI));source="HYPOTHESE_4231" end
        c.source=source;c.forme=schema(tact)
        local prix={}
        for i,p in ipairs(tact) do
            prix[i]={}
            for n,j in ipairs(groupe) do
                local pen=cout(j,p)
                prix[i][n]=pen>99 and 1000000 or ((110-j.scores[p]+pen)*10-j.b10)*100+(p==j.p and 0 or (j.decl[p] and 1 or 2))
            end
        end
        local xi=optimiser(prix,#groupe)
        local function total(solution)
            local s=0
            for i,n in ipairs(solution) do s=s+math.floor(prix[i][n]/100) end
            return 12100-s
        end
        if xi then
            nc=nc+1
            local s=total(xi)
            local titul={}
            for i,n in ipairs(xi) do
                local j,p=groupe[n],tact[i]
                titul[n]=true;j.numero=i;j.affect=nom[p];j.final=j.scores[p];j.malus=cout(j,p)
            end
            -- Un seul candidat par club, parmi les remplaçants crédibles.
            local meilleur,entrant,sortant,cible=nil,nil,nil,nil
            for i,n in ipairs(xi) do
                local j,p=groupe[n],tact[i]
                if p~=0 then
                    for k,z in ipairs(groupe) do
                        local pen=cout(z,p)
                        if not titul[k] and pen<=1 and z.recent and (z.poids or 0)<100/90 then
                            local perte=j.scores[p]-cout(j,p)-z.scores[p]+pen
                            local interet=-perte+z.b10/10+1.5*(1-math.min(1,(z.poids or 0)*.9))
                            if perte<=5 and (not meilleur or interet>meilleur) then
                                meilleur,entrant,sortant,cible=interet,z,j,nom[p]
                            end
                        end
                    end
                end
            end
            if entrant then entrant.essai=cible;entrant.releve=sortant.joueur end
            for i,n in ipairs(xi) do
                local j,p=groupe[n],tact[i]
                local alt=optimiser(prix,#groupe,n)
                if alt then
                    j.perte=(s-total(alt))/10
                    for k,repl in ipairs(alt) do
                        if not titul[repl] then j.entrant=groupe[repl].joueur end
                    end
                    local best=-100000
                    for k,z in ipairs(groupe) do
                        if not titul[k] and z.scores[p] then
                            local val=(z.scores[p]-cout(z,p))*100+z.b10*10-2*cout(z,p)+(z.p==p and 1 or 0)
                            if val>best then best=val;j.direct=z.joueur;j.nivdirect=z.scores[p] end
                        end
                    end
                else j.entrant="PAS_DE_ONZE_COMPLET" end
            end
        else c.source="ONZE_IMPOSSIBLE" end
    end
end
local f,path=nouveau("FC26_Coach_Forme_"..BRANCHE,".csv")
local ok,why=pcall(function()
    assert(f:write("\239\187\191"))
    ligne(f,"coach_v","jour","playerid","birthdate","club_id","apparitions","points_x10","branche","effectif",
        "date_jeu","nom","club","leagueid","OVR","statut_forme","matchs_intervalle","note_intervalle","poids_matchs","forme","entree_suggeree","a_relayer","fiche_lue","controle","source_systeme","systeme","source_feuille","dans_onze_feuille","slot_conseille","role_conseille","niveau_brut","cout_adaptation","remplacant_direct","niveau_remplacant","entrant_apres_reorganisation","perte_totale_si_absent","G","DD","DC","DG","MDC","MD","MC","MG","MOC","AD","BU","AG")
    for _,id in ipairs(ids) do
        local j=joueurs[id];local c=clubs[j.club] or {};local v=j.scores
        ligne(f,2,math.floor(jour),math.floor(id),math.max(0,math.floor(j.naiss or 0)),math.max(0,math.floor(j.club or 0)),
            math.floor(j.app),math.floor(j.pts),BRANCHE,#ids,date,j.joueur,c.nom,lg[j.club],j.ovr,j.info,j.n,j.note,j.poids,j.b10/10,j.essai,j.releve,j.postes,j.etat,c.source,c.forme,c.feuille,
            j.dans_feuille or (c.feuille and "NON" or ""),j.numero,j.affect,j.final,j.malus,j.direct,j.nivdirect,j.entrant,j.perte,
            v[0],v[3],v[5],v[7],v[10],v[12],v[14],v[16],v[18],v[23],v[25],v[27])
    end
end)
local ferme=f:close()
assert(ok,why);assert(ferme,"Échec de fermeture du CSV.")
message(string.format("%d onze(s) théoriques. %d systèmes lus ou paramétrés. %d joueur(s) avec forme évaluée. Vérifier source_systeme.\nAucune écriture en jeu.\n%s",nc,baseLues,actifs,path))
