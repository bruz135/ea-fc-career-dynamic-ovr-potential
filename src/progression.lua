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

