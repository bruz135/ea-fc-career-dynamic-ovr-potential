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
