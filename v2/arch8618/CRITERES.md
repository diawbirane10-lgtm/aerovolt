# Architecture sous 8 618 kg : critères fixés avant le premier calcul (22/12/2026)

Mission de référence (décision du superviseur) : 100 km, 19 passagers. Domaine : simulation, aucune mesure.
Masse de vol simulée : toujours 8 618 kg, la limite EASA CS 23.2005 et FAA 14 CFR 23.2005.
La masse à vide n'est PAS ajustée pour réussir : le calcul donne la masse à vide DISPONIBLE, comparée à des avions publics.

| Id | Exigence | Seuil |
|---|---|---|
| M1 | Masse à vide disponible (cellule, moteurs, onduleurs, systèmes ; sans batterie, réseau HT ni groupe) | >= 4 400 kg : crédible ; >= 5 200 kg : tient avec l'hypothèse du dépôt ; < 4 400 kg : rejet |
| M2 | Trajet 100 km sur batterie seule | charge finale >= 20 % |
| M3 | Réserve finale après le trajet | 30 min d'attente à 450 m, charge >= 10 % à la fin |
| M4 | Perte d'un pack à mi-distance ET groupe absent ou en échec de démarrage | terrain le plus proche avec pack le plus bas >= 10 % |
| M5 | Perte d'un pack en montée | pente >= 2 % |
| M6 | Courant cellule | <= courant continu de la fiche |
| M7 | Température pack | <= 60 °C, départ à 30 °C |

Repères de masse à vide publique : NASA ORBET 3 251 kg sans batterie (aile haubanée avancée, MTOW 8 165 kg, TM-20220015470 tableau 8) ;
Dornier 228 environ 3 739 kg (MTOW 6 400 kg, moteurs compris) ; Beechcraft 1900D environ 4 730 à 4 930 kg (MTOW 7 764 kg, pressurisé, moteurs compris).
Le seuil de 4 400 kg est un choix d'étude : Dornier 228 agrandi à 8 618 kg, turbines remplacées par 10 moteurs électriques.

Fraction cellule/pack : 0,66 (rapport 149/225 du X-57, plus sévère que les 0,72 de la v2). Résistance DC = 1,9 x résistance AC de fiche (rapport supposé, à mesurer).

## Premier balayage (aile du dépôt, k = 0,05) : échec de M1

Aucune cellule ne passe en tout électrique (au mieux 3 973 kg à vide). Hybride de réserve : 4 377 kg, soit 23 kg sous 4 400. Verdict : ÉCHEC, seuil inchangé.

## Second balayage, ajouté avant calcul

- Aile : allongement 11,8 et 41 m² du Cessna 408 SkyCourier, avion certifié à 8 618 kg. k = 1/(pi x 11,8 x 0,80) = 0,0337. Le reste de l'aérodynamique ne change pas.
- Variables libres : taux de montée 4 ou 6 m/s, croisière 70 ou 75 m/s, 900, 1 200 ou 1 800 m.
- Contrepartie obligatoire : cette aile a une masse réelle. Le SkyCourier pèse 5 080 kg à vide (cargo) et environ 5 590 kg (passagers), turbines comprises.

| Id | Exigence | Seuil |
|---|---|---|
| M1 | inchangé | >= 4 400 kg avec 19 passagers, sinon rejet |
| M1b | Nombre de passagers si la masse à vide est celle du dépôt (5 200 kg) ou du SkyCourier cargo (5 080 kg) | publié, quel que soit le résultat |

Correction de mesure (contre nous) : l'attente de 30 min était calculée à 50 m/s, trop près du décrochage lisse (environ 47 m/s). Vitesse minimale imposée : 60 m/s. Balayages refaits.

## Architecture retenue pour Simscape, et critères fixés avant sa première simulation

4 packs 214s10p (cellule Amprius SA88, 301 kWh), 4 canaux 900 V isolés, 10 moteurs double bobinage, 1 turbogénérateur de secours 300 kW
à 4 enroulements isolés, un redresseur de 75 kW par canal. Le groupe est ARRÊTÉ pendant un trajet normal. Il démarre en 45 s sur panne ou en attente.
9 cellules en parallèle donnaient 124 kg de plus, mais 59 °C pour 60 permis : écarté pour manque de marge.
Loi de vol : la règle simple (loi 2). Masse 8 618 kg. Canaux sains : >= 560 V. Cellule : <= 102 A. Température <= 60 °C. 28 V >= 22 V dans tous les cas.

| Id | Essai | Seuil |
|---|---|---|
| S0 | 100 km sans panne, groupe arrêté | charge >= 20 %, énergie servie >= 99,9 % |
| S1 | S0 puis 30 min d'attente, groupe en marche | charge >= 10 % |
| S2 | Perte de chaque pack à mi-distance, groupe OK | posé, pack sain le plus bas >= 10 % |
| S3 | Perte de chaque pack à mi-distance, groupe en échec | idem |
| S4 | Perte du pack A en montée, groupe en échec | pente >= 2 %, puis posé >= 10 % |
| S5 | Double perte à mi-distance : les 6 paires, groupe OK | posé, pack sain le plus bas >= 10 % |
| S6 | Double perte A et B, groupe en échec | publié sans exigence (triple panne) |
| S7 | Court-circuit franc du bus A à mi-distance (10 mohm, coupure à 3 ms) | les 3 autres bus >= 560 V, posé >= 10 % |
| S8 | Vent de face 15 m/s, sans panne | charge >= 20 % |
| S9 | Vent de face 15 m/s et perte du pack A, groupe en échec | posé >= 10 % |
| S10 | Départ à 40 °C et résistance cellule +30 %, perte du pack A, groupe en échec | T <= 60 °C sans refroidissement, puis avec plaque froide 150 W/K |
| S11 | Fenêtres de panne à 10 ms : perte de A, court-circuit de A, démarrage du groupe | bus sains 560 à 1000 V, retour en <= 1 s |
| S12 | Pôles du réseau, pire coin R L C | < -20 1/s |
| R0 | Non-régression du modèle v2 après modification du constructeur | même charge finale à 1e-6 point près |

## Robustesse du dimensionnement, fixée avant calcul

| Id | Essai | Seuil |
|---|---|---|
| R1 | 4 000 tirages sur l'architecture retenue : fraction cellule/pack 0,60 à 0,72 ; rapport de résistance DC/AC 1,5 à 2,5 ; groupe 1,0 à 1,7 kW/kg installé ; traînée parasite +/-10 % ; efficacité d'aile 0,75 à 0,85 ; consommation 0,37 à 0,45 kg/kWh | M1 (>= 4 400 kg, 19 passagers) ET M2, M3, M4, M7 tenus dans >= 90 % des tirages |

## Troisième ajout, après la première matrice et avant tout nouvel essai

Constats publiés : S9 ÉCHEC (9,0 %), S10 sans refroidissement ÉCHEC (66,8 °C), S6 63,0 °C. Deux corrections d'architecture :
la plaque froide (150 W/K par pack) devient partie de la solution, et la loi 2 choisit le terrain le plus proche EN TEMPS DE VOL, vent compris.

| Id | Essai | Seuil |
|---|---|---|
| S9b | Comme S9, avec choix du terrain selon le vent | posé >= 10 % |
| S9c | Vent 15 m/s, perte de A au point le plus défavorable (60,7 km : demi-tour et poursuite durent autant), groupe en échec | posé >= 10 % |
| S6b | Double perte A et B, groupe en échec, plaque froide | publié ; T <= 60 °C et >= 10 % visés |
| S13 | Vent 15 m/s, 40 °C, résistance +30 %, perte de A au point le plus défavorable, groupe en échec, plaque froide | posé >= 10 %, T <= 60 °C |

Correction de mesure S11, seuil inchangé : premier essai en échec (1 001 ms sur les 3 fenêtres), car la loi 2 change la vitesse 1 s après la panne.
La fenêtre mesure le réseau électrique : elle est refaite à demande constante (loi 0), comme F1 dans la v2.

S12, premier essai : ÉCHEC au point « perte de A, groupe en marche » (-16,0 1/s à 20,7 Hz pour -20 exigés), les 3 autres points à -198 1/s.
Cause : redresseur bloqué en limite de puissance sur le canal sans pack. Correction : consigne 720 V au lieu de 800 V sur un canal dont le pack ne débite plus. Seuil inchangé, tous les cas rejoués.

S1, contrôle avant publication : la consigne de 720 V se déclenchait aussi sur des canaux SAINS dont le courant de pack passait près de zéro en descente (canaux A et C : 30 kW fournis au lieu de 75).
Le test restait réussi (14,9 % pour 10 exigés), mais l'architecture ne faisait pas ce qui était annoncé. Correction : la consigne suit l'état du contacteur du pack, pas le courant. Seuils inchangés, S0 à S13 rejoués.
