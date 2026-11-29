# AeroVolt en circuit intégré

## Un fichier et trois sous-systèmes

Ouvrir [AeroVolt.slx](../AeroVolt.slx) sous MATLAB R2024a avec Simulink, Simscape et Simscape Electrical. Le fichier contient le profil de mission et la carte de puissance embarquée. Les trois onglets ci-dessous s'ouvrent depuis le schéma principal.

| Sous-système du sujet 200 | Composants reliés au réseau |
|---|---|
| **1. Stockage** | Pack fini de classe 900 V, résistance interne, contacteur positif, mesure de charge et nœud commun HVDC. |
| **2. Distribution** | Départ commun, convertisseur HT vers 28 V, première réserve régulée, relais de transfert et batteries zonales cockpit et avant. Les départs HT individuels sont visibles dans les deux onglets de traction. |
| **3. Charges** | Deux groupes propulsifs commandés séparément, cinq entraînements équivalents par groupe, auxiliaires HT et charges 28 V de bord dans leurs zones respectives. |

La mission impose une demande à l'arbre sur 150 km. Elle calcule un budget électrique à partir de la charge du pack et de l'autorisation 28 V. Chaque branche R–L/C mesure la tension réelle à son propre nœud et réduit sa demande dans l'enveloppe tension-couple. Le bilan sépare la puissance électrique mesurée par Simscape et la puissance à l'arbre estimée à partir de la carte du banc moteur. Le 28 V réagit à la tension HT mesurée après le contacteur. Les phases de secours sont donc simulées avec la traction sur le même réseau.

## Commande retenue

Le modèle combine la capacité distribuée avec une limite locale de puissance fondée sur la mesure de tension. Chaque zone utilise 4 mΩ, 6 µH et 4,7 mF, avec 2 mF au nœud commun. Le filtre de mesure à 10 ms pilote l'enveloppe de puissance. Les résultats H∞ précédents du banc distinct à deux nœuds justifient la comparaison avec une commande locale. Ils ne valent pas qualification de la stabilité de ce circuit à l'échelle du kilohertz. Les branches partagent le pack, son retour électrique et l'autorisation de propulsion issue de la zone avant. [Résultats de commande sur le banc à deux nœuds](../results/aerovolt_hvdc_two_node_decision.csv)

## Premiers essais sur le circuit couplé

Trois essais de 20 s ont été exécutés sous R2024a avec les mêmes blocs que la mission. La coupure du pack est avancée à 8 s. La deuxième injection a lieu à 13 s si elle est sélectionnée.

| Scénario | Tension minimale cockpit / avant | Source après les injections |
|---|---:|---|
| Nominal | 27,929 / 27,938 V | Pack HT et convertisseur principal |
| Ouverture du pack | 26,843 / 26,852 V | Première réserve, environ 597 W aux bornes |
| Ouverture du pack puis perte de la première réserve | 26,843 / 26,852 V | Batteries zonales, environ 206 W aux bornes |

Dans les deux essais avec coupure, le courant du pack passe sous 18 µA dans la fenêtre mesurée. La puissance propulsive estimée descend à environ 1,4 W dans cette même fenêtre. La tension zonale se stabilise autour de 27,05 V au cockpit et 27,08 V à l'avant dans l'essai à double perte. Le solveur a signalé une difficulté ponctuelle juste après l'ouverture dans l'essai court. Les [relectures à pas resserré](switch_refinement.md) confirment le résultat de continuité du 28 V. Un avertissement de pas minimal reste présent à l'ouverture du pack. [Mesures des essais courts](../results/aerovolt_integrated_short.csv)


## Mission de 2 100 s

Les trois scénarios ont atteint la fin du profil de vol prescrit. Sans perte de source, le pack délivre 404,14 kWh à ses bornes et la puissance mécanique estimée totalise 375,00 kWh. Quand le pack ouvre à 1 700 s, la puissance propulsive estimée descend sous 1 W dans la fenêtre de mesure après stabilisation. La première réserve fournit environ 597 W si elle reste disponible. Quand son régulateur devient indisponible à 1 705 s, les deux packs locaux fournissent ensemble environ 206 W à leurs bornes jusqu'à la fin du scénario. Les minima des deux zones sur la séquence sont 26,84 et 26,85 V.

Ces résultats couvrent le transfert électrique sur un profil prescrit, sans modèle aérodynamique de trajectoire après coupure. Les courbes aux premières millisecondes sont affectées par des avertissements de pas du solveur. La version livrée épure les raccords orphelins du dessin. Les trois essais courts ont été rejoués après cette modification et retrouvent les mêmes résultats. [Tableau de mission](../results/aerovolt_integrated_mission.csv) · [Courbes](../results/aerovolt_integrated_mission.png) · [Schéma](../results/aerovolt_integrated_schematic.png)


## Scénarios

Le bouton **Run** applique la perte du pack à 1 700 s, puis l'indisponibilité injectée de la première réserve à 1 705 s. Le script de validation compare ce scénario à un nominal et à la perte du pack seule. Le contacteur ouvre physiquement le chemin positif du pack. La perte de la première réserve est une seconde injection indépendante.

```matlab
addpath('tests')
run_aerovolt_integrated
```

Les essais DC, AC et mixte documentent le choix d'architecture. Les variantes comparatives restent dans le banc de recherche. Le fichier principal met en fonctionnement une seule topologie retenue, avec les trois options reliées. Sa trajectoire reste prescrite. Le modèle ne résout pas l'aérodynamique après perte de propulsion. [Comparaison sur mission](voltage_et_reserve.md) · [Sujet 200](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/tree/main/projects/Electrification%20of%20Aircraft)
