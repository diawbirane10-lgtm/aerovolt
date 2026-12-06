# AGENTS.md — AeroVolt : cadrage et reprise de travail

## Référentiel commun obligatoire — ingénierie assistée par IA (6 décembre 2026)

Cette règle permanente s'applique à toute contribution humaine ou agentique : recherche, calcul, modélisation, code, simulation, CAO, intégration et documentation. Elle complète les exigences spécifiques du projet sans élargir son périmètre ni autoriser à franchir ses jalons existants. L'IA accélère l'exécution ; le jugement d'ingénierie, les arbitrages et l'acceptation des risques restent sous la responsabilité du porteur de projet.

### Six compétences à exercer explicitement

1. **Cadrage du problème (Problem Framing)** — définir le besoin réel, les fonctions, le domaine de fonctionnement, les interfaces, les exigences et les critères d'acceptation avant de choisir une solution. Identifier ce qui est hors périmètre.
2. **Périmètre et compromis (Scoping and Tradeoffs)** — comparer les alternatives au même service et sous les mêmes contraintes ; quantifier les compromis pertinents (performance, énergie, masse, coûts, délais, sécurité, fabricabilité et complexité). Justifier le témoin et le choix ; indiquer ce qui pourrait inverser la décision.
3. **Intuition physique (Physical Intuition)** — établir les ordres de grandeur, dimensions et unités, bilans, limites physiques et cas limites ; confronter les sorties du solveur aux calculs indépendants et aux lois de conservation. Une sortie plausible n'est pas une preuve.
4. **Pensée systémique (Systems Thinking)** — décomposer en sous-systèmes avec interfaces explicites, vérifier interactions, couplages, rétroactions, propagation des défauts et comportement global. Un sous-système validé isolément ne valide pas l'ensemble.
5. **Jugement de modélisation (Modeling Judgment)** — choisir la fidélité adaptée à la question, expliciter hypothèses, phénomènes inclus/exclus, paramètres et incertitudes ; vérifier convergence, sensibilité, domaine de validité et compatibilité des outils. Distinguer un modèle idéal d'un composant réel ; ne pas utiliser un modèle hors de son domaine démontré.
6. **Processus d'ingénierie (Engineering Workflows)** — appliquer la chaîne exigences → modélisation → conception → vérification et validation → intégration/déploiement, avec retour vers les phases précédentes si une preuve manque. Vérifier que la réalisation correspond effectivement à la configuration conçue et testée.

### Boucle d'exécution et preuves obligatoires

- Avant modification : lire l'état Git et les exigences actives, identifier le témoin versionné, fixer l'hypothèse, les métriques, unités, conditions de comparaison, seuils justifiés et tests de réfutation. Effectuer un prémortem pour les décisions significatives.
- Pendant : procéder par incréments réversibles, privilégier une solution de référence simple, vérifier les équations et dépendances avant exécution ; conserver les preuves brutes et distinguer données de réglage et de validation. Vérifier nominal, limites, incertitudes et défauts pertinents. Employer la fidélité nécessaire, pas la complexité maximale.
- Après : inspecter les résultats et avertissements, comparer au témoin, rechercher la meilleure objection et les contre-exemples, corriger et rejouer les tests affectés et de non-régression. Ne pas déplacer les seuils après observation pour obtenir artificiellement un succès.
- Traçabilité minimale : identifiant d'exigence → hypothèse → modèle/version et configuration → essai/commande → métrique et seuil → résultat → chemin de preuve → statut (PASS, FAIL, BLOCKED, NOT RUN) → limites et décision. Enregistrer l'environnement, les versions, entrées, paramètres, unités, incertitudes et logs nécessaires à la reproduction. Séparer calcul analytique, résultat simulé, compilation, mesure physique et cible.
- Revue agentique : répartir, lorsque des agents sont réellement disponibles, les rôles de cadrage/architecture, modélisation/implémentation, vérification indépendante, critique scientifique/sûreté et intégration. Le vérificateur contrôle les preuves et non seulement le récit du concepteur ; l'intégrateur réconcilie les divergences. Si la revue est auto-effectuée, le déclarer ; ne jamais inventer d'agents, d'essais, de mesures, de citations ou de consensus.
- Jalon de passage : aucune validation déclarée, fabrication, CAO détaillée, intégration matérielle ou mise en service hors des jalons autorisés. Une exigence critique échouée, bloquée ou non testée ne peut être déclarée satisfaite. Une limitation résiduelle n'est acceptable que dans un domaine explicitement borné et avec l'accord requis du porteur. Vérifier à nouveau les interfaces et la conformité de la configuration lors du passage entre outils et vers le matériel.
- Si un outil ou un équipement est inaccessible, documenter le blocage et les essais non exécutés ; ne pas substituer une affirmation à une preuve. Ne jamais publier ou engager de coût, d'action irréversible ou de changement majeur de périmètre sans autorisation explicite.

À chaque livraison, présenter ce qui a été vérifié, les résultats reproductibles, les anomalies ouvertes, les décisions et le prochain test le plus discriminant. Appliquer la boucle concevoir → tester → critiquer → corriger → retester → documenter jusqu'à satisfaction démontrée des critères ou déclaration explicite d'un blocage. Ne pas confondre vitesse d'exécution et qualité de validation.

Source d'inspiration : MathWorks, [6 Engineering Skills That AI Won't Replace](https://www.mathworks.com/videos/6-engineering-skills-that-ai-won-t-replace-1791270005482.html), 6 octobre 2026. Les prescriptions opérationnelles et les jalons ci-dessus constituent notre adaptation au travail agentique, et non une norme ou une certification MathWorks.

**Décision du porteur de projet : 1er décembre 2026.**  
**Phase active : MATLAB-first — architecture électrique et énergétique.**  
**Phase ultérieure : AutoCAD Electrical 2024, uniquement après validation de la conception sous MATLAB.**

Ce fichier est le point d'entrée des agents Codex et des futurs contributeurs. Lire aussi le README et les documents techniques existants. Il fixe le périmètre et les règles de reprise ; il ne remplace ni les exigences officielles du challenge, ni les résultats et limitations détaillés des essais. Les chiffres ci-dessous sont un instantané documentaire, pas une nouvelle exécution.

## 0. Reprise prioritaire — décision du 6 décembre 2026

**Pause AeroVolt du 7 au 13 décembre 2026 : priorité au projet Vector. Reprise AeroVolt à partir du lundi 14 décembre 2026, à l'initiative du porteur.** Ne pas engager de modification des modèles pendant cette pause. Cette note complète le cadrage du 1er décembre ; elle ne valide ni un changement de topologie ni un résultat nouveau.

### Gate A — consolider la référence avant toute bifurcation

1. Vérifier l'état Git/local, figer le commit de référence et reproduire sous R2024a les commandes `run_aerovolt_integrated`, `run_aerovolt_comparable_mission` (après `addpath('tests')`) et les bancs spécialisés existants. Archiver les versions, paramètres, traces, écarts et avertissements. Ne pas écraser les preuves existantes.
2. Traiter l'avertissement de pas minimal à l'ouverture du pack. Tester convergence en pas/tolérances, initialisation et modèles de coupure physiquement justifiés ; comparer énergie, tension et courant. Si les contraintes de commutation restent non identifiables, borner le domaine de validité et séparer le test fonctionnel du 28 V du test de tenue matérielle. Ne pas assimiler un contacteur idéal à une protection de court-circuit.
3. Auditer le couplage réel des trois options du sujet 200 : stockage (SOC, tension, impédance, limites de courant et d'énergie), distribution (AC/DC/mixte, pertes, impédances et protections), charges (demande à l'arbre, enveloppe de tension/couple, auxiliaires et 28 V). Tracer les échanges bidirectionnels de puissance et d'information, les bilans d'énergie et les rétroactions. Distinguer puissance électrique simulée et puissance mécanique estimée. Vérifier l'étude comparative à service égal, les missions typiques et les recommandations destinées aux particuliers, à l'industrie et aux pouvoirs publics prévues par le sujet officiel.
4. Compléter l'enveloppe physique à faible SOC, en particulier 20–22 %, les asymétries, tolérances et retards ; examiner les modes commun et différentiel. Préserver les cas indépendants et la séparation entre ajustement et test.
5. Fermer progressivement le bilan masse-énergie-mission : données et incertitudes pour packs, convertisseurs, câbles aller/retour, capacités, protections et thermique. Comparer à masse/service/énergie initiale cohérents ; ne pas prétendre valider la faisabilité du vol si la trajectoire reste prescrite et la masse non bouclée.
6. Réaliser une analyse fonctionnelle des défauts, notamment le point commun pack/chemin principal, perte de source, départ en défaut et réserve. Définir les services essentiels et l'enveloppe de propulsion dégradée requise, les critères d'isolement et les protections. Ne pas confondre maintien du 28 V et maintien du vol.

Livrable Gate A : matrice exigences → essais → métriques → seuils justifiés → résultats → preuves → limites, avec référence de commit, reproduction des résultats et statut des anomalies. Les lacunes incompatibles avec une comparaison honnête bloquent la bifurcation ; une limitation explicitement bornée peut être acceptée par le porteur pour un sous-banc distinct. Pas de seuil de certification inventé.

### Gate B — hypothèse de recherche, non architecture imposée

Après Gate A et validation du porteur, explorer l'« intelligence architecturale » : rechercher des propriétés de stabilité, partage d'énergie et confinement des défauts par la structure physique avant l'ajout d'algorithmes complexes. Comparer le témoin radial/900 V à des candidats multisources zonaux, anneau ou cellulaire seulement si justifiés ; évaluer des interfaces protégées, capacités et impédances distribuées. Ne pas supposer qu'une topologie nouvelle est originale, plus sûre ou plus légère. Examiner la littérature et établir une contribution falsifiable.

- Point de départ : résultat à 6 mF à capacité totale égale, mode différentiel ajusté +72,92 s^-1 centralisé contre -57,59 s^-1 zonal, pics différentiels 2,103 et 0,261 V dans le banc spécifique (`results/aerovolt_hvdc_two_node.csv`). Ce n'est ni une validation avion ni une preuve à masse identique.
- Formuler un modèle énergétique/port-hamiltonien si les hypothèses le permettent ; considérer charges à puissance constante, limites, dissipations, impédances et changements de configuration. Comparer une approche par passivité/IDA-PBC, impédance virtuelle ou mu-synthesis si un besoin est démontré. H-infini testé, non retenu sur le banc actuel ; garder les résultats. MPC éventuel pour la gestion énergétique à échelle lente. Confirmer licences et compatibilité R2024a.
- Protocole d'ablation : A architecture actuelle + commande locale ; B architecture candidate + même commande locale ; C architecture actuelle + commande avancée ; D architecture candidate + commande avancée. Comparer à conditions identiques et rendre compte des compromis de masse, pertes, stabilité, contraintes, disponibilité propulsive et continuité 28 V. Utiliser un témoin de protections identiques lorsque la topologie le permet et documenter les différences nécessaires. Évaluer également le comportement passif lorsque pertinent. Si B n'apporte pas de gain significatif à contraintes comparables, réviser ou rejeter l'hypothèse ; si D n'améliore pas B, ne pas imposer la commande complexe.
- Avant de revendiquer une rupture, rechercher les travaux les plus proches, définir les critères quantitatifs et les incertitudes avant essais, puis soumettre à une revue contradictoire. Aucun changement de direction majeur sans décision explicite.

### Gate C — préparation d'une éventuelle immersion GEP

Fenêtre de disponibilité envisagée : 25 janvier–9 février 2027, immersion d'une semaine à une dizaine de jours au Smart Grids Test Lab du Green Energy Park, sous réserve d'accord, d'encadrement et d'accès aux équipements. Préparer d'abord un sous-banc HVDC réduit à deux zones, avec scénarios reproductibles et comparaison hors temps réel/temps réel. Vérifier version RT-LAB, compatibilité des blocs, pas fixe, convergence, bande passante, modes de l'ordre du kHz et dépassements de délai d'exécution. HIL uniquement si un contrôleur matériel réel et des interfaces appropriées sont disponibles ; PHIL non requis. Ne pas conditionner la réussite du challenge à cet accès ; prévoir un plan de validation entièrement numérique. Aucun résultat expérimental ni affiliation ne doit être annoncé avant réalisation et autorisation.

**Ordre de reprise proposé :** semaine du 14 décembre = reproduction et audit Gate A, puis corrections ciblées ; ne fixer les dates des Gates B/C qu'après lecture des preuves et validation des priorités. AutoCAD Electrical reste différé. Aucun développement PLC/firmware autonome. Le sujet 200 demeure la référence, avec les trois options intégrées et non juxtaposées.

## 1. Mission et objectif

AeroVolt est le projet intégrateur de l'année universitaire 2026–2027 en génie électrique et systèmes intelligents (GESI), et répond au [MathWorks Project 200 — Electrification of Aircraft](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/tree/main/projects/Electrification%20of%20Aircraft).

Concevoir, dimensionner, comparer et valider une architecture électrique et énergétique cohérente pour l'avion commuter original de 19 passagers étudié dans ce dépôt. Conserver les trois axes du sujet (stockage, distribution électrique, charges) et l'étude comparative AC/DC/mixte. Vérifier les exigences officielles et leur traçabilité avant toute modification substantielle.

Le projet doit démontrer une contribution d'ingénierie et de recherche mesurable : service propulsif et essentiel rendu, bilan énergétique, tenue en tension, stabilité, masse installée, protections, continuité de service et sûreté. Ne pas transformer le projet en collection de logiciels ou en assemblage de fonctionnalités sans besoin démontré.

## 2. Décisions de périmètre non négociables

| Sujet | Décision |
|---|---|
| MATLAB R2024a | Environnement principal de calcul, modélisation, simulation et vérification. |
| Simulink / Simscape / Simscape Electrical | Priorité absolue ; développer et valider le système électrique et énergétique intégré. |
| Stateflow | Autorisé si utile pour la logique séquentielle et la supervision dans le modèle MATLAB. |
| Autres toolboxes MATLAB | Utiliser selon disponibilité et besoin justifié, sans dépendances superflues. |
| AutoCAD Electrical 2024 | Phase différée : transposition détaillée de l'architecture validée. Ne pas commencer les plans maintenant. |
| CODESYS, TIA Portal, PLC, firmware C/C++, matériel embarqué | Reportés ; aucun développement autonome d'automate dans la phase actuelle. |
| Python | Vérification indépendante ponctuelle si utile ; pas de remplacement du modèle de référence MATLAB. |
| Caneco, ETAP et autres CAO/calcul | Pas de nouveau chantier logiciel dans le périmètre actuel. |
| Fabrication, qualification/certification réelle, faisceaux mécaniques 3D | Hors périmètre actuel. |

Ne pas imposer un nombre d'automates, une topologie redondante, une tension de bus ou un type d'appareillage pour des raisons pédagogiques. L'architecture doit découler des exigences, des résultats et des compromis physiques. Ne pas ajouter de relais, sectionneur ou disjoncteur sans fonction justifiée.

## 3. Reprise : état documenté du dépôt au 01/12/2026

La branche de référence est `main`. Avant toute intervention, contrôler l'état Git, les derniers commits et l'état local ; des modifications plus récentes peuvent exister. Ne pas écraser le travail existant.

### Fichiers de référence

| Chemin | Rôle |
|---|---|
| [README.md](README.md) | Vue d'ensemble, résultats et commandes. |
| [AeroVolt.slx](AeroVolt.slx) | Circuit intégré autonome de référence (stockage, distribution, charges). |
| [models/](models/) | Hypothèses physiques, réglages, construction des circuits et logique de mission. |
| [tests/](tests/) | Bancs comparatifs, transitoires, essais intégrés et scripts de validation. |
| [results/](results/) | Données mesurées en simulation, traces, figures et preuves existantes. |
| [docs/aerovolt_circuit_integre.md](docs/aerovolt_circuit_integre.md) | Architecture intégrée, contrôle local et pistes de commande. |
| [docs/mission_comparable.md](docs/mission_comparable.md) | Comparaison à service égal et méthodes. |
| [docs/voltage_et_reserve.md](docs/voltage_et_reserve.md) | Sensibilité tension/SOC et enveloppe de fonctionnement. |
| [docs/switch_refinement.md](docs/switch_refinement.md) | Relectures à pas resserré lors des transferts. |
| [docs/contactor_study.md](docs/contactor_study.md) | Sensibilité de l'ouverture du contacteur HT. |

### Acquis à préserver

- Architecture de référence DC de classe 900 V, pack fini de 600 kWh nominaux dans la comparaison, deux groupes de traction, dix voies équivalentes, distribution auxiliaire 28 V et réserves essentielles. Les variantes AC et mixte restent des alternatives à comparer, pas des réseaux à ajouter artificiellement au circuit principal.
- Sur 75 km à service modélisé égal : 216,65 kWh DC, 219,64 kWh AC, 218,50 kWh mixte.
- Sur 150 km à pleine charge initiale : le DC et les variantes AC/mixte à 600 V satisfont la demande modélisée ; les variantes à 480 V présentent des déficits propulsifs. Le démarrage à 95 % SOC révèle la contrainte de réserve.
- Circuit intégré : perte du pack à 1700 s puis indisponibilité de la première réserve à 1705 s ; minima documentés d'environ 26,84 V et 26,85 V dans les deux zones essentielles. Cela démontre une continuité électrique modélisée du 28 V, pas une poursuite de vol sûre après perte de propulsion.
- Le banc distinct à deux nœuds a comparé la capacité distribuée et le contrôle local au H∞. La rampe locale 540–550 V reste le témoin retenu ; ne pas présenter H∞, Sugeno, MPC ou un autre contrôle comme validé sans preuve spécifique.

### Limites ouvertes importantes

- La trajectoire de vol est prescrite ; aucune dynamique aérodynamique après perte de propulsion n'est résolue.
- Le circuit intégré estime la puissance mécanique à partir de cartes ; les convertisseurs moyennés et interrupteurs idéalisés ne valident pas les contraintes de commutation, d'arc ou de qualification matérielle.
- Un avertissement de pas minimal du solveur persiste à l'ouverture du pack, malgré les raffinements de pas. La continuité du 28 V est documentée, mais les pics de contrainte HT et l'énergie dissipée ne sont pas qualifiés pour choisir du matériel.
- La plage SOC 20–22 % reste à documenter par des points physiques ; les masses installées, le refroidissement, les protections et les défauts comparables AC/DC/mixte restent à approfondir.
- L'applicabilité des seuils et hypothèses de conception aux exigences aéronautiques doit être établie : le seuil de 25,7 V est un critère AeroVolt, pas une certification.

## 4. Phase active : exploiter la puissance de MATLAB

### 4.1 Architecture et bilan énergétique

Consolider l'avion de référence et les exigences de mission : demande à l'arbre, charges essentielles/non essentielles, profils de puissance, SOC, réserve, tension minimale et continuité de service. Comparer DC, AC et mixte avec les mêmes conditions et les mêmes services. Ne pas confondre économie d'énergie et délestage involontaire.

Documenter les bus, sources, chemins aller/retour, convertisseurs, charges, flux de puissance, pertes et modes de fonctionnement. Vérifier la conservation de l'énergie et les unités. Séparer hypothèses, valeurs issues de datasheets et résultats calculés.

### 4.2 Dimensionnement électrique et appareillage

Dimensionner selon les besoins démontrés :

- Batteries, BMS fonctionnel, convertisseurs, machines, bus, capacités et inductances de ligne.
- Conducteurs, sections, chute de tension, courant admissible, pertes, masse, contraintes thermiques et diélectriques ; tenir compte des conditions d'installation, altitude et température.
- Contacteurs, relais de commande et de protection, fusibles, disjoncteurs DC et dispositifs statiques ou hybrides si pertinents. Distinguer commande, protection, interruption de défaut et isolement de maintenance.
- Précharge, décharge, capteurs, alimentation des commandes et retours d'état, selon la topologie retenue.
- Courants de défaut et contributions des batteries, convertisseurs et capacités ; coordination des protections, déclenchement, isolement de la zone et continuité des services nécessaires.

Un sectionneur ne remplace pas un organe de coupure de défaut. Un contacteur nominal n'est pas automatiquement capable d'interrompre un court-circuit DC. Vérifier pouvoir de coupure, tension, courant, énergie, tenue transitoire, temporisations et environnement avant de choisir une référence réelle. Si les données physiques ne sont pas disponibles, conserver un modèle paramétrique et indiquer les limites plutôt que d'inventer un équipement qualifié.

### 4.3 Modélisation et contrôle

Privilégier les blocs natifs Simscape Electrical et les modèles physiques dont le niveau de fidélité est adapté à la question. Utiliser des modèles moyennés pour les missions longues et des fenêtres transitoires détaillées quand nécessaire. Vérifier solveurs, initialisations, pas, sensibilités et convergence. Préserver la traçabilité des configurations et scripts de construction.

Utiliser les outils MATLAB disponibles selon le besoin : linéarisation, représentation d'état, analyse fréquentielle, commande robuste, optimisation, balayages paramétriques, Simulink Test ou équivalent, Fuzzy Logic et MPC si leur valeur est démontrée. Vérifier les licences et fonctions disponibles sous R2024a. Une commande plus complexe doit battre un témoin équitable sur des métriques pertinentes, sans dégrader la sûreté ni la stabilité. Ne jamais imposer l'IA si une solution déterministe plus simple satisfait le besoin.

### 4.4 Stateflow : intelligence fonctionnelle, pas un chantier PLC

Si nécessaire, introduire ou consolider une logique d'états dans le modèle existant. Examiner d'abord les commandes déjà implémentées. Une architecture possible couvre :
- Initialisation, autodiagnostic, autorisations, précharge et mise sous tension si requis par le circuit.
- Fonctionnement nominal, gestion de l'énergie et des réserves, limites tension/SOC/température.
- Détection et gestion des indisponibilités, isolation, transfert des sources, reconfiguration/délestage justifiés et modes dégradés.
- Retours d'état, interverrouillages, temporisations maximales et comportement en cas de capteur invalide ou de perte de supervision.

Garder les boucles rapides et protections critiques indépendantes de la supervision ; un ordre logiciel ne doit jamais masquer une protection. Distinguer la simulation fonctionnelle d'un calculateur et sa réalisation matérielle. Ne pas développer Ladder, SCL, CODESYS, TIA Portal ou firmware pour satisfaire artificiellement cet objectif. Ne pas promettre de qualification avionique.

### 4.5 Vérification et validation

Maintenir une matrice exigence → modèle → essai → métrique → seuil justifié → résultat → preuve → statut. Tester nominal, limites de mission et défaillances pertinentes : faibles tensions/SOC, perte de source, perte de réserve, défaut de départ, asymétrie, pertes de mesures/commande selon l'architecture. Définir l'état sûr et les services nécessaires pour chaque scénario ; ne pas supposer qu'une coupure générale est sûre en vol.

Métriques : énergie source à service égal, énergie mécanique servie/non servie, tensions min/max par zone, courants et contraintes, temps de récupération/isolement/transfert, continuité essentielle, rendement, réserve, masse, stabilité et sensibilité. Distinguer les résultats de simulation des mesures matérielles. Documenter les incertitudes, limites, anomalies solveur et tests non exécutés.

## 5. Ordre de reprise conseillé pour Codex

1. Lire le dépôt et les documents listés, examiner les scripts, les paramètres et les résultats existants ; identifier ce qui est réellement terminé, partiel ou ouvert.
2. Reproduire le témoin R2024a avant de le modifier. Depuis la racine :
   
   ```matlab
   addpath('tests')
   run_aerovolt_integrated
   run_aerovolt_comparable_mission
   ```
   
   Utiliser les commandes spécialisées documentées dans les études tension/réserve, contacteur et raffinement quand pertinentes. Vérifier temps de calcul, dépendances et fichiers de sortie ; conserver les preuves de référence.
3. Choisir la prochaine lacune critique d'architecture et définir un protocole quantitatif. Priorités candidates : contraintes de commutation/protection non résolues, comparaison à masse et service cohérents, faible SOC, puis comparaison contrôleur local/adaptatif/Sugeno si utile. L'ordre précis dépend de l'état réel du dépôt ; ne pas refaire un essai déjà résolu.
4. Implémenter la modification minimale dans le modèle et/ou les scripts existants. Éviter une réécriture complète ; préserver le modèle intégré et les bancs comparatifs.
5. Exécuter les essais, comparer au témoin, examiner écarts et limites, corriger puis rejouer. Ne pas masquer un avertissement pour déclarer un test réussi.
6. Mettre à jour le document technique concerné et le journal de reprise ci-dessous avec les commandes réellement exécutées, métriques, chemins des preuves et prochaine action. En l'absence de MATLAB, déclarer explicitement l'impossibilité d'exécution ; ne pas remplacer une preuve Simscape par un résultat inventé.

## 6. Référentiels et démarche sécurité

Établir une matrice d'applicabilité selon le type d'avion, la base de certification envisagée et les fonctions. Vérifier éditions et textes primaires avant d'en tirer des valeurs. Pistes à instruire : EASA SC E-19, CS-23 ou CS-25 selon le cas, SAE AS50881 (câblage), ARP4754B/ARP4761A (développement et sûreté), RTCA DO-160 (environnement), IEC 60617 (symboles) et principes électrotechniques IEC pertinents. Les normes d'installations terrestres ne remplacent pas les exigences aéronautiques. Ne pas revendiquer de conformité ou certification sans preuve et périmètre appropriés.

Analyser les défaillances (AMDEC/FTA selon le besoin), la propagation et les fonctions essentielles ; justifier les protections et la redondance par la sécurité et la performance, non par leur seule présence.

## 7. Gate de passage vers AutoCAD Electrical

**Ne pas lancer cette phase avant la fin de la conception MATLAB et la validation explicite du porteur de projet.** Préparer uniquement les données nécessaires au fil du travail MATLAB, sans créer de chantier CAO parallèle.

Avant le passage, vérifier :
- Exigences et trois axes du challenge couverts ; architecture de référence retenue et justifiée par comparaison.
- Modèle intégré reproductible, dimensionnement et fonctionnement nominal documentés.
- Logique de supervision utile intégrée/validée ; protections locales définies et coordonnées.
- Scénarios et critères d'acceptation vérifiés ; limitations résiduelles identifiées et acceptées pour le niveau d'étude.
- Caractéristiques des composants, liaisons, signaux, retours électriques, interfaces et notes de calcul suffisamment définis pour dessiner sans inventer.

Le passage de phase est une décision d'ingénierie, pas une simple date ni la présence d'un fichier SLX.

## 8. Phase ultérieure : transposition dans AutoCAD Electrical 2024

AutoCAD Electrical documentera fidèlement l'architecture validée dans MATLAB. Ce n'est pas une migration de l'algorithme Stateflow, ni un moteur de simulation, ni un remplacement des notes de calcul. Aucun export automatique intégral SLX → DWG n'est supposé.

Le dossier CAO visera, selon le périmètre final :
- Architecture générale, schémas unifilaires et multifilaires de puissance, stockage, distribution et charges.
- Appareillage réellement justifié, conducteurs, retours et liaisons de référence, connecteurs, borniers et repérage.
- Schémas de commande électrique pertinents : alimentations, bobines, relais d'interface, retours d'état, capteurs et chaînes de déclenchement indépendantes si nécessaires.
- Représentation du ou des calculateurs par interfaces électriques (alimentation, E/S, communication, broches et signaux justifiés). La logique interne reste documentée dans Stateflow/Simulink ; ne pas inventer une carte électronique ni programmer un automate.
- Carnet de câbles, nomenclature, références croisées et cartouches, révisions et notes de calcul associées.

Créer un référentiel commun d'équipements et de liaisons : ID stable, chemin Simulink, fonction, tension/courant, paramètres, référence/source, statut de validation, connexions et signaux, plan AutoCAD futur. Choisir un format simple versionné (CSV/table ou dictionnaire MATLAB exportable), sans refondre inutilement les données existantes. Toute modification de topologie pendant la CAO doit retourner dans la boucle de validation MATLAB et être approuvée avant de figer les plans.

## 9. Méthode de travail : loop engineering et prémortem

Avant chaque changement significatif : expliciter hypothèse, exigence, risque principal et critère de réussite ; challenger la solution par premiers principes et une comparaison équitable. Procéder par boucle concevoir → simuler → mesurer → critiquer → corriger → rejouer → documenter. Utiliser des revues indépendantes ou agents spécialisés si réellement disponibles ; ne pas prétendre qu'une revue indépendante a eu lieu si ce n'est pas le cas.

Préserver les travaux antérieurs, les fichiers de référence et les résultats reproductibles. Les versions majeures de modèle et résultats doivent rester traçables. Ne jamais publier de chiffres non vérifiés, ni modifier le caractère privé du dépôt. Respecter les licences des références et l'attribution de l'IA.

Prémortem : risques principaux = dérive du périmètre, complexité de commande inutile, conclusions à service inégal, artefacts numériques, protection insuffisamment modélisée et désynchronisation future CAO/modèle. Toute proposition doit expliquer comment elle réduit au moins un besoin ou risque démontré.

## 10. Journal de reprise (à maintenir)

### 2026-12-01 — Décision de cadrage

- Le porteur de projet confirme : priorité à MATLAB/Simulink/Simscape Electrical et Stateflow si nécessaire ; focalisation sur architecture électrique et énergétique. AutoCAD après conception et validation MATLAB. PLC/firmware différés.
- Ce document est ajouté comme consigne de reprise à la racine. Aucun modèle, script, résultat ou document technique existant n'est modifié par cette décision.
- État documentaire : voir section 3 et les études existantes. Le modèle SLX binaire n'a pas été ouvert ni exécuté lors de la rédaction de ce fichier.
- Prochaine session : inspecter l'état réel du dépôt/local, reproduire le témoin, identifier la lacune critique et engager une boucle de validation MATLAB ; ne pas commencer AutoCAD.

Pour chaque session ultérieure, ajouter : date, commit/modèles concernés, objectif, modifications, commandes et environnement, résultats avec preuves, limites/blockers, prochaine action, décision éventuelle de périmètre.

**Principe directeur : MATLAB démontre le comportement du système ; les calculs justifient son dimensionnement ; AutoCAD Electrical documentera comment l'architecture validée est électriquement construite et interconnectée.**
