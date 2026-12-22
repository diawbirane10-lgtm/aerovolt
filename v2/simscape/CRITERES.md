# Critères Simscape, fixés avant le premier essai (22/12/2026)

Données : `av_params(4)`. Seule différence voulue : 43 cellules en parallèle (entier) au lieu de 43,27.
Départ à 100 % de charge, 30 °C, packs adiabatiques. Domaine : simulation moyennée, sans mesure matérielle.

| Id | Exigence | Seuil |
|---|---|---|
| B1 | Tension à vide pleine charge / 10 % | 214 x courbe cellule, écart <= 0,5 % |
| B2 | Énergie d'un pack déchargé à C/5 | écart <= 5 % avec 43 x 214 x 16,2 Wh |
| B3 | Résistance du pack à 50 % | écart <= 2 % avec 1,10 x 214/43 x 15 mohm |
| B4 | Masse du pack | écart <= 2 % avec cellules / 0,72 |
| B5 | Échauffement adiabatique à 8 A/cellule, 600 s | écart <= 5 % avec le calcul R.I².t/(m.cp) |
| N0 | Mission sans panne, 100 et 150 km | puissance servie >= 99,9 % de l'énergie demandée, SOC final >= 20 % |
| H1a | Perte d'un pack : palier tenu | puissance servie >= 99,5 % de la demande après 10 s |
| H1b | Perte en montée (t = 150 s) | pente >= 2 % pendant les 60 s suivantes |
| H1c | Moteurs | les 10 moteurs fournissent une puissance |
| H1d | Terrain le plus proche | atteint avec le pack le PLUS BAS à >= 10 % |
| H1e | Courant cellule | <= 45 A |
| H1f | Température pack | <= 60 °C |
| H1g | 28 V cockpit et avant | >= 22 V jusqu'au terrain |
| H1h | Tension des canaux sains | >= 560 V (aucun délestage par le limiteur) |
| H2 | Modes électriques (module > 50 rad/s) | partie réelle < -20 1/s, avec C -20 %, L +20 %, R -20 % |
| H3 | DC le plus économe à service égal | >= 90 % de 4000 tirages masse et pertes |

H1 est jugée pour chaque pack, à 150 s et à mi-distance, pour 100 km (référence) et 150 km (cas limite).
La panne à mi-distance est jugée comme dans `run_H1_pack_loss.m` : palier maintenu, aucun crédit de descente.

## Ajout avant essai des lois avancées (22/12/2026, après les deux premiers cas, avant tout essai de loi 1 à 3)

Corrections issues des deux premiers cas : calibre des canaux calculé aussi à 1 800 m, polarité du convertisseur 28 V,
température jugée à l'arrivée et non après. H1d d'origine (palier, sans descente) reste jugée et publiée telle quelle.

Lois après panne : 0 palier 75 m/s jusqu'à 10 % (critère H1 d'origine) ; 1 témoin, palier 75 m/s puis descente standard de la mission ;
2 règle simple, vitesse de finesse maximale puis plané, partage local ; 3 MPC à horizon glissant (vitesse et partage des bobinages) surveillé, repli sur 1.

| Id | Exigence | Seuil |
|---|---|---|
| A1 | Arrivée au sol, pire pack perdu à mi-distance | pack le plus bas >= 10 %, H1e à H1h tenus |
| A2 | Intérêt de la loi 2 ou 3 | énergie utile restante du pack le plus bas : >= 3 % de mission possible en plus que le témoin 1 |
| A3 | Intérêt du MPC face à la règle simple | >= 1 point de charge en plus sur le pack le plus bas, sinon la règle simple est retenue |
| A4 | MPC en défaut (sortie NaN) à partir de 60 s après la panne | A1 tenu grâce au repli |
| C1 | Amortissement rapide optimisé contre passe-haut fixe | >= 20 % de capacité en moins au même critère H2, sinon le passe-haut fixe est retenu |

## Second ajout, avant essai (22/12/2026, 03:45)

Constat qui motive l'ajout : sur packs identiques à 150 km, premiers vols : règle simple 20,16 %, MPC 20,12 %. A3 échoue et reste publiée ainsi.
Question nouvelle : le partage prédictif sert-il quand les packs ne sont PLUS identiques ?

| Id | Exigence | Seuil |
|---|---|---|
| A5 | Pack C vieilli (capacité -15 %, résistance +30 %), perte de A à mi-distance de 150 km : MPC contre règle simple | >= 1 point de charge en plus sur le pack le plus bas, sinon le MPC est rejeté ici aussi |
| F1 | Fenêtre de panne, superviseur 10 ms | canaux sains entre 560 et 1000 V, 28 V >= 22 V, puissance revenue à 5 % de l'écart en <= 1 s |

Correction de mesure, sans changer de seuil : l'arrivée des lois 1 à 3 était jugée un échantillon trop tôt ; elle exige maintenant distance atteinte ET altitude <= 100 m.
Banc batterie : premier essai B2 et B3 en échec car la source de courant chargeait le pack (R = -82,1 mohm) ; polarité corrigée.
Mesure de F1 (après premier essai) : en montée, les canaux sains sont déjà à leur limite, leur puissance ne change pas et « 5 % de l'écart » devient une division par presque zéro. Plancher ajouté : 1 % de la puissance finale. Cas refaits.
C1 : la marge de disque (>= 80 % de celle du passe-haut fixe) était exigée dans le script mais oubliée dans ce tableau. Le compensateur optimisé réussit C1 tel qu'écrit et reste écarté pour cette marge.
