# Journal d'équipe — Laboratoire 3 : Du C vulnérable au SPARK prouvé
**Cours :** CEG 4799 A00 / CSI 4539 A00 (Automne 2026)  
**Équipe :**
- **Membre A :** Michel Ulrich Kouomou Tchuenteu
- **Membre B :** Binta Chériff Bah

---

## 1. Rotation des rôles (Inversion par rapport au Laboratoire 2)

Conformément aux exigences du laboratoire 3, les rôles de **Conception/Contrats** et de **Preuve/Validation** ont été inversés par rapport au laboratoire 2 et alternés entre les séances afin que chaque membre écrive au moins un contrat et diagnostique au moins un échec de preuve :

| Période / Séance | Membre A (Michel Ulrich Kouomou Tchuenteu) | Membre B (<Nom_Coequipier>) | Exigences & Essais couverts |
| :--- | :--- | :--- | :--- |
| **Rappel — Fin Lab 2** | Validation dynamique & harnais d'essai | Conception Ada & contrôles de contrainte | Base du corpus d'essai |
| **Séance 1 (3 nov. 2026)** | **Conception & Contrats initiaux :** Création de `prj.gpr`, désignation `SPARK_Mode => On`, écriture des sous-types contraints (`Buffer_Index`, `Buffer_Length`, `Safe_Buffer`) et des contrats de flux (`Global`, `Depends`). | **Analyse de flux & Harnais :** Exécution de `gnatprove --mode=flow`, diagnostic et correction des avertissements d'initialisation sur `Sanitized`, amorçage du jeu d'essai commun. | E1, E2, début E3, E6 (Essai T1) |
| **Entre-séances (3–10 nov. 2026)** | **Preuve d'intégrité & Diagnostic T3 (Cas 1) :** Exécution de `gnatprove --mode=prove`, diagnostic de l'échec de preuve lié à l'absence de `pragma Loop_Invariant` (propriété vraie mais non démontrable en l'état), rédaction de `vuln_validator.c`. | **Contrats complets & Diagnostic T3 (Cas 2) :** Écriture du prédicat `Admissible_Char` (`Static_Predicate`), de la précondition `Pre` et de la postcondition fonctionnelle `Post` (E3, E7); diagnostic de l'échec de preuve sans précondition `Raw_Input'First = 1` (spécification incomplète). | E3, E4, E5, E6, E7 (Essais T2, T3, T5) |
| **Séance 2 (10 nov. 2026)** | **Validation comparative C ↔ SPARK & Démo :** Exécution côte à côte des 12 cas d'essai sur les binaires C et Ada/SPARK, vérification finale du taux de preuve à 100 % et démonstration en direct. | **Vérification finale & Validateur légué :** Revue des contrats, isolation et rangement du paquet prouvé dans `spark_validator/` pour le moniteur du laboratoire 5, démonstration en direct. | E4, E5, E6, E7 (Essais T1 à T5) |

---

## 2. Journal chronologique des séances et des essais (T1 à T5)

### Séance 1 — Mardi 3 novembre 2026 (14 h 30 – 17 h 20)
* **Mise en place du projet GPR et isolation SPARK (E1) :**
  * Création du fichier `prj.gpr` activant `-gnata` (vérification dynamique des contrats à l'exécution) et `--level=2 --counterexamples=on` pour `GNATprove`.
  * Isolation stricte : `validator.ads` et `validator.adb` portent `with SPARK_Mode => On`, tandis que `test_harness.adb` (qui dépend de `Ada.Text_IO`) demeure hors SPARK.
* **Analyse de flux et élimination des avertissements (E2 — Essai T1) :**
  * *Problème rencontré :* Lors du premier appel à `gnatprove -P prj.gpr --mode=flow`, l'outil a signalé que le paramètre `Sanitized` (de mode `out`) pouvait ne pas être initialisé en cas de retour anticipé sur entrée invalide.
  * *Résolution :* Ajout d'une initialisation systématique `Sanitized := (others => ASCII.NUL); Out_Len := 0; Is_Valid := False;` en tête de procédure et lors du rejet d'un caractère hors politique.
  * *Résultat T1 :* `gnatprove -P prj.gpr --mode=flow --report=all` termine avec **0 erreur et 0 avertissement**.

### Travail entre les séances — Du 3 au 10 novembre 2026
* **Rédaction des contrats de validation et propriété fonctionnelle (E3, E4, E7 — Essais T2 & T5) :**
  * Définition du prédicat statique `Admissible_Char` par liste blanche (`'a'..'z'`, `'A'..'Z'`, `'0'..'9'`, `'_'`, `'-'`, `'.'`) afin de bloquer tous les métacaractères d'interpréteur (`;`, `|`, `&`, `$`, `` ` ``) et chaînes de format (`%x`, `%n`) issus du corpus des laboratoires 1 et 2.
  * Ajout de la précondition `Pre => Raw_Input'First = 1` et de la postcondition complète garantissant à la fois l'absence de débordement (E3/E4) et la conformité fonctionnelle de chaque caractère copié (Bonus E7).
* **Diagnostic croisé de deux échecs de preuve (E5 — Essai T3) :**
  1. *Échec diagnostiqué par Membre A (Propriété vraie mais non démontrable en l'état) :* Sans `pragma Loop_Invariant`, `GNATprove` échoue sur la postcondition `Is_Valid_Char (Sanitized (I))` avec le contre-exemple `I = 1, Sanitized = (1 => ASCII.NUL, others => 'a')`. Ajout de l'invariant de boucle quantifié sur `1 .. I` pour permettre au solveur SMT de conserver la propriété entre les itérations.
  2. *Échec diagnostiqué par Membre B (Spécification incomplète) :* En omettant `Pre => Raw_Input'First = 1`, `GNATprove` signale `medium: array index check might fail [Raw_Input'First = 2]`. Restauration de la précondition explicite sur l'indice de départ des chaînes Ada non contraintes.

### Séance 2 — Mardi 10 novembre 2026 (14 h 30 – 17 h 20)
* **Preuve finale à 100 % (E4, E7 — Essais T2 & T5) :**
  * Exécution de `gnatprove -P prj.gpr --mode=prove --level=2 --report=all` : **100 % des obligations de vérification déchargées** (absence de débordement d'indice, absence de violation de sous-type, maintien de l'invariant et postcondition fonctionnelle). Aucun `pragma Suppress` ni `pragma Assume` n'a été utilisé.
* **Comparaison C ↔ Ada/SPARK sur 12 cas d'essai (E6 — Essai T4, Composante L3-A) :**
  * Exécution du binaire C de référence (`c_ref/vuln_validator`) et du binaire Ada/SPARK (`obj/test_harness`) sur les 12 cas communs (`TC01` à `TC12` : entrées normales, chaîne vide, bornes exactes 64/65/70, injections shell, format string `%n` et traversée de chemin `../`).
  * Constat : La version C accepte les charges d'injection et subit un débordement de tampon dès 64–70 caractères (octet nul hors borne / corruption de pile avec `strcpy`), tandis que la version SPARK rejette sûrement toutes les entrées hors politique (`TC04`, `TC06`–`TC12`) avec un tampon nettoyé à `ASCII.NUL`.

---

## 3. Décisions techniques et traitement des désaccords

1. **Choix de la signature en cas d'entrée invalide (Exception vs Booléen d'état) :**
   * *Discussion :* Au laboratoire 2, la version Ada levait une exception lors d'un débordement. Un membre proposait de conserver une exception, tandis que l'autre proposait un paramètre de sortie `Is_Valid : out Boolean`.
   * *Décision retenue :* Utilisation de `Is_Valid : out Boolean` avec nettoyage explicite du tampon (`ASCII.NUL`) et `Out_Len := 0`. Ce choix facilite la preuve formelle d'absence d'exception en SPARK et permet d'exprimer une postcondition fonctionnelle complète (Bonus E7) directement réutilisable par le moniteur de politique du laboratoire 5.
2. **Gestion des chaînes Ada à bornes dynamiques (`Raw_Input'First`) :**
   * *Décision retenue :* Imposer `Pre => Raw_Input'First = 1` dans le contrat de `Validate_Input` afin de garder une indexation directe `1 .. Raw_Input'Length` lisible et vérifiable sans risque de dépassement d'entier lors du calcul d'un décalage d'indice.

---

## 4. Traçabilité Git et Validateur légué (Critère D3)

* **Historique des commits principaux :**
  * `<hash_commit_1>` — *Michel Ulrich Kouomou Tchuenteu* : Mise en place de `prj.gpr`, spécification initiale `validator.ads` (`SPARK_Mode`, sous-types, `Global`/`Depends`).
  * `<hash_commit_2>` — *<Nom_Coequipier>* : Implémentation de `validator.adb`, correction de l'analyse de flux (`--mode=flow` propre) et création de `test_harness.adb`.
  * `<hash_commit_3>` — *<Nom_Coequipier>* : Ajout du `Static_Predicate` (`Admissible_Char`), des contrats `Pre`/`Post` (E3, E7) et diagnostic de la spécification incomplète (T3).
  * `<hash_commit_4>` — *Michel Ulrich Kouomou Tchuenteu* : Ajout du `pragma Loop_Invariant`, preuve à 100 % (`--mode=prove`), diagnostic de l'invariant manquant (T3) et référence C (`vuln_validator.c`) pour L3-A.
* **Validateur légué pour le Laboratoire 5 :**
  * Le paquet prouvé (`validator.ads`, `validator.adb`) et son fichier projet (`prj.gpr`) sont archivés et prêts à être importés comme composante de validation d'entrée du moniteur de sécurité au projet final.
