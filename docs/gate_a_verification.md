# Consolidation de la référence MATLAB

## Configuration

Référence Git `2b9ff91dbd3ecbdf3c151499210226cf220dd1e8`, MATLAB R2024a 24.1.0.2537033, Simulink, Simscape et Simscape Electrical. Les essais sont exécutés dans une copie isolée. Le SHA-256 de `AeroVolt.slx` est `df1a463a726b58cd141b1ec8fa534d645857cf6ee1698594c43b9fd56ba278b4`.

## Matrice de preuve du sujet 200

| Exigence | Hypothèse et essai | Critère et preuve | Domaine et statut |
|---|---|---|---|
| Stockage à capacité finie | Pack équivalent, profils prescrits, ouverture à 1 700 s, réserve de mission à 20 % | Conservation charge-courant, bilan de puissance, limites de tension et puissance servie. [Mission physique](../results/aerovolt_integrated_mission.csv) · [Banc 22 %](../results/aerovolt_voltage_reserve_bench.csv) | Résultats de simulation. Données thermiques, BMS et masse installée à établir. |
| Distribution et continuité essentielle | DC intégré, comparatif AC/DC/mixte au même service, perte primaire puis indisponibilité de la première réserve | Vérifier par zone au seuil de conception de 25,7 V et comparer les énergies à service égal. [Relectures de commutation](../results/aerovolt_switch_refinement.csv) · [Comparatif à service égal](../results/aerovolt_voltage_mission.csv) | PASS fonctionnel borné pour les deux transferts simulés. Contraintes du contacteur HT et sélectivité de départ intégrée ouvertes. |
| Charges et propulsion | Deux branches dans le modèle DC et dynamomètre simulé dans le banc de composants | Puissance à l'arbre et énergie non servie par scénario, service essentiel préservé. [Banc électromécanique](../results/aerovolt_drive_points.csv) · [Circuit intégré](aerovolt_circuit_integre.md) | La mission estime la puissance à l'arbre par carte. La poursuite du vol ne peut être évaluée avec la trajectoire prescrite. |

Le point dur reste la divergence entre preuve fonctionnelle et preuve d'appareillage. Le pas minimal à l'ouverture du pack et l'absence de paramètres mécaniques de contact empêchent de retenir des valeurs de crête ou de dissipations pour un dimensionnement. [Étude du contacteur](contactor_study.md)

L'analyse reste limitée au Gate A. Le prochain essai de protection intégré doit distinguer le défaut d'un départ, un témoin sain et un capteur indisponible. Relever le courant par chemin, le temps d'isolement, la marge de tension et l'énergie servie par zone. Le bilan masse-énergie doit inclure câble aller-retour, convertisseurs, refroidissement et protections afin d'évaluer la sensibilité du choix AC/DC/mixte.

## Reproduction du 6 décembre 2026

Les comparaisons relisent les colonnes numériques des CSV au commit de référence. Les tolérances fixées avant lecture étaient de 0,01 V sur les minima, 0,01 kWh sur les énergies principales et 0,25 W sur la puissance des réserves zonales. Pour les fenêtres rapides, le temps de prise de relais est comparé à 0,5 ms et les indicateurs de durée sous seuil doivent rester identiques. L'égalité des sorties mesurées dans ces comparaisons ne couvre pas tous les états internes.

- `run_aerovolt_integrated` reproduit les trois profils de 2 100 s. Les valeurs comparées sont identiques au CSV de référence. Le scénario double perte donne 26,84346 V au cockpit, 26,85167 V à l'avant et 205,892 W moyens aux bornes des batteries zonales. L'ouverture du pack produit toujours un avertissement de pas minimal.
- `run_aerovolt_comparable_mission` reproduit les neuf cas de référence. Les valeurs comparées d'énergie, de service et de durée de déficit sont identiques au CSV de référence.

- `run_aerovolt_comparable_mission("voltage")` reproduit les 21 cas du comparatif de tension et réserve. Les énergies et déficits contrôlés sont identiques au CSV de référence.
- `run_aerovolt_switch_refinement` reproduit les six fenêtres rapides. Les temps de prise de relais, minima 28 V et indicateurs sous seuil contrôlés sont identiques. L'ouverture HT signale toujours un pas minimal. Les six relectures restaurées signalent aussi une différence de checksum d'interface de l'état sauvegardé.
- `run_aerovolt_contactor_study` reproduit les huit sensibilités. Le pas minimal reste signalé dans huit cas sur huit. Les minima 28 V et temps de prise de relais contrôlés sont identiques au tableau de référence.

La reproduction numérique des 47 cas est acquise sur les métriques suivies. Le Gate A complet reste ouvert sur le dimensionnement de la coupure HT, le défaut intégré d'un départ et la boucle masse-énergie.

## Extension du banc à faible charge

Le mode `run_aerovolt_drive_points("reserve_low_soc")` exécute 24 essais à 65 kW et 3 000 tr/min par voie. Il compare DC, AC et mixte, les deux derniers avec le réglage nominal 600 V. Les états initiaux sont 22 %, 21,5 %, 21 % et 20,1 %. La résistance série équivalente est testée à 0,150 Ω et 0,165 Ω. Le cas à 0,150 Ω reproduit les trois témoins précédents à 22 %. Une demande est considérée servie si l'écart de puissance moyenne à l'arbre est inférieur à 12 W, le critère existant du banc. [Résultats détaillés](../results/aerovolt_voltage_low_soc_bench.csv)

| Charge initiale | Résistance équivalente | DC | AC 600 | Mixte 600 |
|---|---:|---:|---:|---:|
| 22 % | 0,150 Ω | 65,00 kW | 65,00 kW | 65,00 kW |
| 21,5 % | 0,150 Ω | 65,00 kW | 64,48 kW | 65,00 kW |
| 21,5 % | 0,165 Ω | 65,00 kW | 63,52 kW | 64,36 kW |
| 20,1 % | 0,165 Ω | 65,00 kW | 54,26 kW | 54,99 kW |

Les 24 cas conservent une tension auxiliaire simulée minimale d'environ 28,41 V. Le banc emploie un dynamomètre à vitesse imposée et un modèle de convertisseur auxiliaire régulé. La résistance reproduit la chute d'un pack commun pour dix voies symétriques. Le cas à +10 % est une sensibilité synthétique. Le banc ne représente ni le comportement de la commande de mission à 20 % exact, ni le repli 540–550 V du circuit intégré, ni une coupure du pack. Le DC est donc plus tolérant au faible SOC dans cet essai de composant, sous ces paramètres.
