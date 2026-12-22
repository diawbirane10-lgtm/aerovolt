# AeroVolt v2 : l'avion se pose-t-il après la perte d'un pack ?

22/12/2026, MATLAB R2024a. **Tout est simulation**, aucune mesure matérielle. Critères écrits avant essai, ajouts datés : [CRITERES.md](simscape/CRITERES.md). Contrôle fait par l'IA qui a écrit le code : **pas encore de relecture indépendante**.

## Réponse courte

- **À 100 km, oui**, quel que soit le pack perdu, en montée ou à mi-distance, même avec le critère le plus sévère.
- **À 150 km, non avec le critère d'origine** (palier à 75 m/s, sans compter la descente) : il manque 11,6 km. **Oui si le pilote automatique change de vitesse puis plane** : arrivée avec 20,1 à 20,2 % de charge sur le pack le plus bas.
- **Le MPC n'est pas retenu** : il ne fait pas mieux que la règle simple, même avec un pack vieilli.

![Charge des packs](simscape/figures/fig_soc_150km.png)

## Verdict par hypothèse

| Hypothèse | Verdict | Mesure simulée | Limite |
|---|---|---|---|
| Batterie, B1 à B5 | PASS | énergie +4,0 %, résistance et masse à moins de 0,01 % | 5 % sur l'énergie |
| Vol sans panne, N0 | PASS à 100, 150, 160 km ; FAIL à 170 km | charge finale 50,4 / 25,5 / 20,4 / 15,3 % | 20 % |
| H1, perte en montée | PASS, 8 cas sur 8 | pente 5,6 % | 2 % |
| H1, mi-distance, 100 km | PASS, 4 sur 4 | marge +32 km, 51,8 °C | 0 km, 60 °C |
| H1, mi-distance, 150 km, critère d'origine | **FAIL, 4 sur 4** | marge -11,6 km | 0 km |
| F1, 200 ms autour de la panne | PASS, 8 sur 8 | canaux sains 748 à 828 V, 28 V >= 26,7 V, retour en 4,4 ms | 560 V, 22 V, 1 s |
| H2, 0,66 mF avec amortissement local | PASS, 4 points | pôle le plus lent -198 1/s | -20 1/s |
| H2, 0,66 mF SANS amortissement | **FAIL après panne** | +93 1/s à 869 Hz | -20 1/s |
| H2, 0,17 mF, minimum du modèle réduit | **FAIL après panne** | +209 1/s à 2,1 kHz | -20 1/s |
| H3, le DC est le meilleur choix | PASS | 99,98 % des 4 000 tirages | 90 % |

H3 est testée sur un banc séparé d'un canal (DC, AC, mixte). Le modèle à 4 canaux est en DC seulement et ne prouve rien sur H3.

## Lois de commande après panne

Pack le plus bas à l'arrivée, perte de A à mi-distance :

| Loi | 150 km | 165 km | 150 km, pack C vieilli |
|---|---|---|---|
| 1, témoin : 75 m/s puis descente standard | 15,5 % | 6,1 % (FAIL) | 11,0 % |
| **2, retenue : vitesse de meilleure finesse puis plané** | **20,2 %** | **11,1 %** | **16,0 %** |
| 3, MPC surveillé (vitesse et partage des bobinages) | 20,1 % | 10,9 % | 15,6 % |
| 3, MPC en défaut 60 s après la panne, repli sur 1 | 15,6 % | non testé | non testé |

| Critère | Verdict | Lecture |
|---|---|---|
| A1 arrivée à 150 km | PASS | les 4 packs avec la loi 2 ; seulement A pour les lois 1 et 3 |
| A2 loi 2 utile | PASS | vérifiée à 165 km contre 158,8 km interpolés pour le témoin, soit +3,9 % au moins |
| A3 MPC mieux que la règle simple | **FAIL** | -0,04 point à 150 km, -0,24 à 165 km |
| A4 repli si le MPC tombe en défaut | PASS | le repli mène à l'arrivée |
| A5 MPC utile avec un pack vieilli | **FAIL** | -0,40 point |
| C1 amortissement optimisé | **écarté** | 95 % de capacité en moins : le critère écrit est atteint. Mais la marge de stabilité tombe de 1,33 à 0,44 |

À 150 km, l'essentiel du passage de FAIL à PASS vient de la descente, comptée dans les lois 1 à 3. La vitesse et le plané ajoutent 4,7 points de charge.

À 165 km, la loi 2 atteint 59,8 °C pour 60 °C permis : la température devient aussi limitante que la charge.

![Panne à l'échelle de la milliseconde](simscape/figures/fig_fault_window.png)

## Ce que Simscape a changé

1. **Canaux sous-dimensionnés de 4 %.** La puissance de montée est maximale à 1 800 m, pas au sol. Premier vol : 99,25 % d'énergie servie, FAIL. Bobinage passé de 72,6 à 76,0 kW, puis PASS.
2. **Capacité : 0,25 mF tient, 0,17 mF non.** Le modèle réduit ne testait pas la pleine puissance à 30 % de charge après panne. On garde 0,66 mF ; 0,25 mF est une piste d'allègement.
3. **L'avantage du DC est mince.** À masse égale, 471,4 kWh contre 473,1 en AC : 0,4 %. C'est la masse des convertisseurs qui décide. Avec 162 kg de protections DC en plus, l'avantage médian disparaît.
4. **Modèle réduit rejoué après correction** : marge à 150 km -10,5 km (avant : -9,75) ; plus longue mission à 4 packs 120 km (avant : 122,5).

## Limites à ne pas cacher

- Masse d'environ 11,26 t, au-dessus des 8,618 t de la catégorie CS-23.
- Courbe de tension, masse d'intégration, protections et vieillissement : hypothèses. La masse du pack (B4) reprend la même hypothèse que l'étude, ce n'est pas une preuve indépendante.
- Packs sans refroidissement, air calme, pas de remise de gaz ni de déroutement. Le plané arrive avec 3 % de marge.
- Convertisseurs moyennés : pas de découpage, pas d'arc réel (rampe de 2 ms), pas de sélectivité des fusibles.
- Une seule panne à la fois. Double panne, court-circuit de bus et panne d'onduleur : NOT RUN.
- H2 vérifiée en 4 points de vol et un seul coin de tolérance, le plus défavorable supposé.
- Topologie à double bobinage : déjà brevetée, [US 12006048](https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/12006048). Voir [la veille](docs/VEILLE_CONCURRENTS.md).

## Contribution défendable

Une règle de vol simple, sans calcul lourd, transforme la perte d'un pack en arrivée à 150 km ; un MPC testé dans les mêmes conditions ne l'améliore pas. Ce résultat négatif, vérifié sur un réseau électrique complet, est plus solide devant le jury qu'un MPC affiché sans témoin.

## Suite proposée

1. Double panne et court-circuit de bus, critères écrits d'abord.
2. Refroidissement et vent de face : la température limite déjà la loi 2.
3. Comparaison avec un avion à turbopropulseurs et plusieurs missions types, demandées en version avancée du sujet.
4. Relecture humaine, traduction en anglais, vidéo de 3 à 5 min.
