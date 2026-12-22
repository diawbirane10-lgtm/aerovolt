# AeroVolt sous 8 618 kg : nouvelle architecture pour 100 km

22/12/2026, MATLAB R2024a. **Tout est simulation.** Critères écrits avant essai, ajouts datés : [CRITERES.md](CRITERES.md). Pas encore de relecture humaine.

## Réponse courte

- **Oui, l'avion passe sous 8 618 kg**, avec 19 passagers sur 100 km, **si la cellule de l'avion pèse au plus 4 635 kg à vide** (moteurs et onduleurs compris ; sans batterie, réseau haute tension ni groupe).
- **Avec une cellule aussi lourde que celle d'un avion actuel, il transporte 13 ou 14 passagers**, pas 19 (5 200 kg dans le dépôt, 5 080 kg pour le Cessna SkyCourier cargo).
- Il se pose après toute perte d'un ou deux packs et après un court-circuit de bus, groupe en marche.

![Masse à vide disponible](figures/fig_empty_mass.png)

## Ce qui change

| | v2 (11,26 t) | Nouvelle architecture |
|---|---|---|
| Masse au décollage | 11 260 kg | **8 618 kg** |
| Batterie | 4 x 214s43p Molicel P45B, 600 kWh, environ 3 600 kg | 4 x 214s10p Amprius SA88, 301 kWh, 1 252 kg |
| Réserve | 20 % de charge | 20 % de charge **et 30 min d'attente** |
| Secours | aucun | turbogénérateur 300 kW, 250 kg, plus 90 kg de carburant |
| Aile | allongement 8 supposé | allongement 11,8, comme le SkyCourier |
| Vol | 6 m/s, 1 800 m, 75 m/s | 4 m/s, 900 m, 70 m/s |
| Refroidissement | aucun | plaque froide 150 W/K par pack |

Le trajet normal reste **100 % sur batterie, groupe arrêté**. Le groupe a 4 enroulements isolés et un redresseur par canal : les 4 canaux restent indépendants. Il peut même réalimenter le canal d'un pack perdu.

**Pourquoi pas du tout électrique ?** La réserve de 30 min coûte autant que le trajet. Avec la même aile, le tout électrique laisse 4 412 kg à vide, soit 12 kg de marge sur le seuil. Le groupe en ajoute 223, et couvre les pannes.

## Résultats

| Essai | Verdict | Mesure simulée | Limite |
|---|---|---|---|
| Vol normal 100 km | PASS | 38,6 %, 47,4 °C | 20 % |
| + 30 min d'attente | PASS | 23,6 %, 49,0 °C, 61 kg de carburant | 10 % |
| Perte d'un pack, groupe OK, 4 cas | PASS | 56,4 % | 10 % |
| Perte d'un pack, groupe en échec, 4 cas | PASS | 34,6 à 34,7 %, 50,3 °C | 10 % |
| Perte en montée, groupe en échec | PASS | 3,6 % | pente 2 % |
| Double perte, groupe OK, 6 paires | PASS | 47,8 à 49,8 %, 47,1 à 48,0 °C | 10 % |
| Court-circuit du bus A | PASS | 55,7 %, 3 bus >= 711 V | 10 % |
| Vent de face 15 m/s | PASS | 20,4 % | 20 % |
| Vent, perte de A, groupe en échec, sans choix du terrain | **FAIL** | 9,0 % | 10 % |
| Même cas, terrain choisi selon le vent | PASS | 32,4 % | 10 % |
| Même cas, panne au pire endroit | PASS | 15,5 % | 10 % |
| 40 °C, résistance +30 %, sans refroidissement | **FAIL** | 66,8 °C | 60 °C |
| Même cas, plaque froide | PASS | 57,3 °C | 60 °C |
| Double perte et groupe en échec, sans plaque froide | **FAIL** | 63,0 °C, 19,3 % | 60 °C |
| Même cas, plaque froide | PASS | 53,8 °C, 19,3 % | 60 °C, 10 % |
| Vent, 40 °C, résistance +30 %, perte de A, groupe en échec | **FAIL** | 60,8 °C, 14,8 % | 60 °C |
| Panne vue à 10 ms, 3 cas | PASS | bus sains 706 à 727 V, retour en 5,7 ms, court-circuit 6,9 kA | 560 V, 1 s |
| Stabilité, 4 points | PASS après correction | pôle le plus lent -198 1/s | -20 1/s |
| 4 000 tirages d'hypothèses | PASS | 92,9 % des tirages ; masse à vide 4 517 à 4 761 kg (5 à 95 %) | 90 % |

![Pannes](figures/fig_windows.png)

## Ce que les essais ont changé

1. **Demi-tour selon le vent.** « Le terrain le plus proche en kilomètres » était une mauvaise règle. Le plus proche en temps de vol fait passer le même cas de l'échec à la réussite.
2. **Redresseur du groupe.** Sur un canal sans pack, il se bloquait en limite de puissance et la tension n'était presque plus amortie (-16 1/s, FAIL). Une consigne plus basse (720 V) corrige le défaut. Première version de cette correction : elle se déclenchait aussi sur des canaux sains pendant l'attente (14,9 % au lieu de 23,6 %). Elle suit maintenant l'état du contacteur du pack.
3. **10 cellules en parallèle et non 9.** L'optimum de masse finissait à 59 °C pour 60 permis.

## Limites à ne pas cacher

- **La masse à vide est l'hypothèse décisive.** 4 635 kg, c'est 9 % de moins que le SkyCourier cargo (5 080 kg, turbines comprises). La NASA vise 3 251 kg, mais avec une aile haubanée avancée. Aucun calcul de structure n'a été fait ici.
- **Durée de vie de la batterie : le point faible commercial.** La fiche SA88 annonce 200 cycles à décharge complète et demande une compression de 30 PSI. Ce serait un remplacement après quelques mois de service.
- Résistance continue de la cellule (1,9 fois la valeur alternative), courbe de tension, masse d'intégration (0,66) et groupe (1,2 kW/kg installé) : hypothèses, à mesurer ou à faire confirmer.
- Le pack 214s10p est un modèle tabulaire Simscape. Il n'a pas été généré par Simscape Battery comme celui de la v2.
- La plaque froide est un échange vers un liquide à température fixe : pompe, échangeur et leur consommation ne sont pas modélisés.
- La règle opérationnelle de réserve pour un avion électrique reste à confirmer dans les textes officiels ; 30 min est notre choix.
- Attente et vent : air calme ou vent constant, sans rafale ni remise de gaz. Panne d'onduleur et feu de batterie : NOT RUN.
- **H3 — comparaison quantitative AC / DC / hybride AC/DC : NON VALIDÉE pour l'architecture 8 618 kg.** Les comparaisons centralisée / zonale distribuée / HVDC multicanal portent sur la topologie de distribution et ne démontrent pas la supériorité du DC sur l'AC ou l'hybride. Le rapport indique que H3 n'a pas été rejouée pour cette architecture ; les éventuels résultats antérieurs doivent être retrouvés et audités avant toute réutilisation. Ne pas déclarer l'option de comparaison AC/DC du sujet MathWorks #200 achevée.

### Reprise H3 — protocole à exécuter (NOT RUN)

- Point de départ : architecture 8 618 kg, mission 100 km, quatre packs 214s10p (301 kWh), groupe de secours 300 kW, modèle `aerovolt_8618.slx`, MATLAB R2024a. Conserver les résultats existants comme référence DC, sans les extrapoler aux variantes AC et hybrides.
- Définir trois variantes comparables : distribution AC, DC et hybride AC/DC. Documenter tensions, fréquence AC, interfaces de conversion, câblage, protections, redondance et hypothèses de masse/rendement. Distinguer choix du type de distribution et choix topologique.
- Fixer avant simulation les mêmes exigences de mission, charges utiles et auxiliaires, profil de vol, réserve, environnement thermique et objectifs de continuité de service. Autoriser un dimensionnement propre à chaque variante ; documenter tout écart de masse ou de faisabilité. Ne pas imposer une masse identique en masquant les écarts de composants.
- Quantifier pour chaque variante : masse installée (kg), énergie consommée (kWh), pertes par sous-système (kWh), rendement sur mission (% avec frontière explicitée), SOC final (%), température maximale (°C), qualité de tension/fréquence selon le réseau et énergie non servie (kWh). Comparer également les défauts équivalents et le temps de rétablissement (ms).
- Vérifier bilans énergétiques, cohérence des unités, convergence numérique, sensibilités aux hypothèses et cas limites. Reprendre les critères applicables de [CRITERES.md](CRITERES.md) ; définir les critères spécifiques AC avant les essais.
- Livrables attendus : modèles et scripts reproductibles, paramètres sourcés, matrice de scénarios, CSV des résultats, tableau comparatif et justification du choix final. Statut H3 : NOT RUN pour la configuration actuelle jusqu'à production et revue de ces preuves. Aucun résultat AC ou hybride n'est revendiqué ici.
- Décision ouverte : conserver ou réviser le choix HVDC selon les résultats. Cette étape ne constitue ni validation matérielle ni certification aéronautique.

### Extension H3 — plan factoriel topologie × distribution (NOT RUN)

La topologie (centralisée, zonale distribuée, multicanal) et la nature de distribution (AC, DC, hybride AC/DC) sont deux facteurs distincts. Définir précisément leurs frontières, chemins de puissance et domaines de défaillance avant de construire les variantes ; une architecture zonale peut aussi être multicanal. La matrice ci-dessous est un plan d'étude, pas une affirmation que les neuf variantes sont toutes réalisables.

| Topologie | AC | DC | Hybride AC/DC |
|---|---|---|---|
| Centralisée | À construire/auditer | À auditer/rejouer | À construire/auditer |
| Zonale distribuée | À construire/auditer | À auditer/rejouer | À construire/auditer |
| Multicanal | NOT RUN | Référence simulée, reproduction à faire | NOT RUN |

**Ordre d'exécution :**
1. H3a — Reproduire intégralement la référence 8 618 kg dans MATLAB R2024a à partir des modèles, paramètres, scripts et CSV existants. Vérifier les écarts par rapport aux résultats archivés avec des tolérances définies avant essai ; signaler les anomalies d'indicateurs, notamment le cas S4, sans modifier silencieusement la référence.
2. H3b — Comparer en priorité les trois variantes multicanal, à quatre domaines de distribution indépendants lorsque faisable. Définir les interfaces batteries, générateur de secours, propulsion et charges critiques ; dimensionner conversion, protections, câbles, refroidissement et commande pour chaque variante. En AC, spécifier fréquence, tension, synchronisation si sources parallèles et qualité de puissance ; en hybride, expliciter les frontières AC/DC. Ne pas présumer qu'un étage DC/DC ou AC/AC est nécessaire sans justification.
3. H3c — Étendre aux neuf cellules de la matrice sous exigences fonctionnelles communes. Identifier les variantes irréalisables et justifier leur exclusion ; analyser les effets propres de la topologie et de la distribution ainsi que leurs interactions. Ne pas confondre une différence de redondance ou de masse avec un effet intrinsèque AC/DC.

**Comparabilité et acceptation :** conserver mission 100 km, profil de vol, charge utile cible, réserve, conditions environnementales et exigences de continuité ; appliquer des contraintes de masse et de sécurité identiques, sans masquer les écarts de dimensionnement. Comparer défauts fonctionnellement équivalents (perte de source, de canal, court-circuit, défaut de conversion), y compris les cas combinés pertinents. Documenter les différences de protection et de dynamique. Distinguer modèles moyennés et commutés ; ne pas déduire une validation de protection physique d'un modèle moyenné. Fixer les seuils et tolérances avant exécution, vérifier les bilans et sensibilités. Rapporter les échecs et les cas non exécutés.

**Livrables :** manifeste des neuf configurations avec statut et provenance, modèles/scripts R2024a, matrice d'exigences et scénarios, résultats CSV, comparaison multicritère (masse, énergie, pertes, thermique, stabilité, continuité), analyse des interactions et décision argumentée. Tester la sensibilité aux pondérations si un score agrégé est utilisé. Le choix HVDC multicanal reste révisable. Aucun nouveau résultat n'est revendiqué par cette extension documentaire.

### H3 — cahier d'exécution détaillé et maîtrise du périmètre (22/12/2026, NOT RUN)

Source primaire : [MathWorks Project #200, Electrification of Aircraft](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/blob/main/projects/Electrification%20of%20Aircraft/README.md), blob c624788174f9a3510a561f1148578d7e52f239d2 consulté le 22/12/2026. Le sujet propose de partir d'un modèle d'avion électrique MATLAB/Simulink/Simscape existant, d'étudier stockage (masse, taille, rendement), distribution AC/DC/mixte ou charges détaillées, de calculer rendement et puissance pour plusieurs vols typiques et de formuler des recommandations chiffrées pour individus, industrie et gouvernement. Les travaux avancés proposent de combiner les options, de paramétrer capacités passagers et lieux géographiques, et de construire une référence conventionnelle de propulsion ou d'actionnement. AeroVolt combine les trois options ; cela n'impose pas de modéliser toutes les technologies de stockage ni toutes les charges proposées. La matrice neuf configurations, les défauts, les seuils internes et le HIL ne sont pas des exigences explicites du sujet #200.

**Périmètre :** énergie électrique embarquée, conversion, distribution, propulsion et charges essentielles ; modèle de vol suffisant pour déterminer la demande. Pas de conception aérodynamique/structurelle complète, certification, IA embarquée ou développement de pile à combustible sans décision motivée. Le groupe de secours est une variante hybride interne ; conserver une référence tout électrique et comptabiliser séparément énergie batterie, carburant et émissions si étudiées. Ne pas qualifier le système de zéro émission sur la seule base du trajet nominal. Vérifier et documenter le lien avec les modèles de référence MathWorks et les modifications réellement réalisées ; ne pas inventer une filiation.

#### Registre des essais à exécuter

| ID | Essai et méthode | Preuve / critère |
|---|---|---|
| H3-01 | Inventaire des modèles, scripts, toolboxes R2024a, versions, paramètres et résultats anciens H3 ; figer SHA et environnement | manifeste, dépendances, procédure de reproduction ; anciens résultats non transférés sans preuve |
| H3-02 | Rejouer référence S0–S13, variantes S6b/S9b/S9c et R0/R1 ; comparer aux CSV archivés | écarts et tolérances préfixées ; critères CRITERES.md ; aucun PASS automatique |
| H3-03 | Audit S4 : arrivée, posé, énergie servie, pente, SOC ; vérifier unités et dénominateurs de tous les indicateurs | tests unitaires sur traces, corriger indicateurs puis rejouer ; conserver avant/après |
| H3-04 | Bilan masse et volume : cellules, intégration, convertisseurs, câbles, protections, refroidissement, groupe/carburant, charges et cellule avion | kg, L ou m³, hypothèses sourcées ; M1/M1b ; 19 passagers conditionnels, pas de structure validée |
| H3-05 | Bilan énergétique par phase : sol, montée, croisière, descente, attente ; énergie batterie, carburant, propulsion, auxiliaires et pertes | kW/kWh, frontières, résidu énergétique et tolérance fixée avant essai ; S0/S1 |
| H3-06 | Modèles de stockage : OCV/SOC, résistance DC, courant, température, vieillissement en sensibilité ; comparer données SA88 et hypothèses | courbes, limites M6/M7, incertitudes ; pas de durée de vie validée |
| H3-07 | Modèles charges : propulsion couple/vitesse/rendement et auxiliaires critiques/non critiques, transitoires de demande | profils et cartes sourcés, bilan puissance, énergie non servie ; ne pas prétendre modéliser toutes les charges |
| H3-08 | Définir variantes AC/DC/hybride multicanal : tensions, fréquence, mise à la terre, interfaces, pertes, isolation, redondance et dimensionnement | schémas, nomenclature, paramètres et justification ; revue faisabilité avant simulation |
| H3-09 | Comparaison nominale des trois variantes multicanal puis des neuf cellules faisables | même service et contraintes ; masse, volume, rendement, énergie, SOC, température ; publier échecs |
| H3-10 | Plusieurs vols typiques : référence 100 km, trajet plus court et trajet plus long dans domaine admissible ; profils et réserve préfixés, pas de distance choisie après résultats | puissance crête/moyenne, énergie par phase, kWh/passager-km si occupation explicite, faisabilité et limites |
| H3-11 | Variation charge utile, capacités passagers et environnement géographique (altitude, température, vent) | scénarios sourcés et paramétrés ; travail avancé, priorité après H3-10 |
| H3-12 | Transitoires de charge, démarrage/arrêt groupe, transitions de mode et saturation convertisseurs | traces temporelles, temps de réponse, énergie non servie, marges ; délais physiques distincts des fenêtres accélérées |
| H3-13 | Perte de chaque source/canal, perte de deux canaux, défaut en montée/croisière, groupe indisponible, défaut onduleur | matrice de défauts fonctionnellement équivalents, S2–S6 et critères applicables ; défaut onduleur NOT RUN |
| H3-14 | Courts-circuits et isolement : DC et AC selon protections adaptées, propagation et sélectivité | courant crête, énergie de défaut, temps de coupure, tension/fréquence saines ; coupure imposée ≠ validation de disjoncteur ; modèles commutés si nécessaire |
| H3-15 | Qualité de puissance et stabilité : points de fonctionnement, linéarisation, saturation, échelons ; AC fréquence/RMS/THD si modèle commuté ; DC ondulation si résolue | pôles, marges, traces ; S11/S12 pour référence, seuils AC à fixer avant calcul ; pas de THD déduite d'un modèle moyenné |
| H3-16 | Thermique : rejouer S10/S6b/S13, modéliser pompe/échangeur et consommation, sensibilité température liquide et débit | T max, énergie refroidissement, marge thermique ; S13 reste FAIL jusqu'à preuve contraire |
| H3-17 | Cas combinés vent, température, résistance, perte de canal, secours indisponible ; pire instant de panne et choix terrain | SOC, T, pente, posé, énergie non servie ; distinguer exigences et stress exploratoires |
| H3-18 | Robustesse : R1 puis sensibilités communes aux variantes et incertitudes propres ; graines fixées, distributions justifiées, convergence | taux de réussite conditionnel et intervalles, pas de probabilité de sécurité aéronautique |
| H3-19 | Vérification numérique : pas solveur, tolérances, convergence, conservation, non-régression et comparaison analytique simple | journaux et tests automatisés ; aucune valeur inventée en cas d'échec d'exécution |
| H3-20 | Référence conventionnelle de propulsion ou actionnement si faisable, même service rendu | comparaison énergie/masse avec frontières explicites ; travail avancé, non bloquant pour H3 de base |
| H3-21 | Synthèse multicritère et recommandations aux passagers, industrie, gouvernement | résultats quantifiés, hypothèses, compromis et limites ; pas de recommandation politique non étayée |
| H3-22 | Traçabilité GenAI : contributions significatives, propositions rejetées, vérification humaine et numérique, reproductibilité | journal et exemples reliés aux commits/tests ; vérifier séparément règlement général du challenge avant soumission |
| H3-23 | SIL puis HIL ciblé si modèle consolidé et plateforme disponible | interfaces, pas temps réel, latence, critères et rapport ; hors exigence explicite #200, aucune validation matérielle revendiquée |

#### Jalons et règles de décision

- G-H3a : H3-01 à 07 et 19 pour la référence. Si reproduction échoue, isoler l'écart et ne pas lancer une comparaison prétendument validée. Les défauts déjà connus restent ouverts.
- G-H3b : H3-08 à 10, 12 à 19 pour les trois variantes multicanal. Priorité à la comparaison quantitative demandée par le sujet, avant extension à neuf variantes. Fixer critères spécifiques AC et hybrides, tolérances numériques, profils supplémentaires et paramètres avant calcul dans un fichier daté ; aucune valeur arbitraire présentée comme norme.
- G-H3c : étendre H3-09 aux neuf cellules faisables, H3-11 et H3-20 selon ressources, puis H3-21/22. H3-23 après consolidation, sans bloquer les résultats numériques exigés par MathWorks. Si délai ou complexité augmente, réduire les extensions avancées avant de sacrifier la comparaison de distribution et les profils de vol.
- Pour chaque essai : ID, exigence source (MathWorks / interne / avancé), configuration, hypothèses, version modèle, script, données d'entrée, seuil préfixé, résultat avec unité, PASS/FAIL/NOT RUN/BLOCKED, preuve CSV/figure/log, limites et action corrective. Ne pas modifier rétroactivement les critères ; dater toute révision et conserver le résultat initial. Toute nouvelle architecture ou extension hors périmètre doit être motivée et approuvée si elle change le projet.
- Livrables à créer pendant l'exécution : manifeste de reproduction, registre des exigences et tests, paramètres communs/propres, scripts MATLAB R2024a, modèles Simulink/Simscape, résultats CSV, figures et rapport comparatif. Ne pas déclarer les fichiers créés avant leur existence. Le rapport final doit distinguer calcul, simulation et mesure.

## Suite proposée

1. Bilan de masse de la cellule d'avion : c'est lui qui décide entre 13 et 19 passagers.
2. Choix de cellule selon la durée de vie, pas seulement la masse.
3. Exécuter H3a, H3b puis H3c selon le protocole étendu ci-dessus avant de conclure sur le choix de topologie et de distribution.
4. Relecture humaine, traduction en anglais, vidéo de 3 à 5 min.

## Sources

[CS-23, EASA](https://www.easa.europa.eu/en/document-library/easy-access-rules/online-publications/easy-access-rules-normal-category-aeroplanes?page=4) ·
[SkyCourier cargo](https://cessna.txtav.com/en/turboprop/skycourier-freighter) · [SkyCourier, allongement et masse à vide passagers](https://en.wikipedia.org/wiki/Cessna_408) ·
[NASA TM-20220015470](https://ntrs.nasa.gov/citations/20220015470) · [catalogue Amprius 2026](https://amprius.com/documents/Amprius_Product_Catalog.pdf) ·
[pack du X-57, 225 vers 149 Wh/kg](https://ntrs.nasa.gov/api/citations/20210009584/downloads/AIAA_BatteryScaling.pdf) · [turbogénérateur 400 kW, 185 à 200 kg à sec](https://frontierindia.com/new-russian-engines-revealed-for-light-aircraft-helicopters-and-drones/)
