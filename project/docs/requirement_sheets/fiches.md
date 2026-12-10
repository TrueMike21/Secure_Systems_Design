# Fiches d'exigence

Les rapports cités sont dans `monitor/proof/`.

## R7 : décision prouvée
- **Contrat** : `Politique.Decider`, `Autorise = Dans_Politique (P)`.
- **Essais** : D01 à D12. **Preuve** : `rapport_preuve.txt`. Mutation X2 détectée.
- **Limite** : `Dans_Politique` est la spécification. La preuve ne dit pas qu'elle correspond à
  `politique.md` ni au pare-feu : c'est le rôle de la relecture et de R8.

## M1 : validation
- **Contrat** : `Validator.Validate_Input`, repris du laboratoire 3 (256 octets, espace ajouté).
  Le corps est inchangé ; la postcondition exige maintenant une cause pour chaque refus.
- **Essais** : V01 à V04, corpus X01 à X34. Mutation X1 détectée.
- **À confirmer avec l'assistant** : l'espace dans le jeu admissible.

## M2 : liste blanche et rôles
- **Grammaire** : `commande [option]`, un seul espace, une option au plus.

| Commande | Options | Lecteur | Opérateur | Administrateur |
|---|---|---|---|---|
| `read` | `-v` | oui | oui | oui |
| `status` | `-v` | oui | oui | oui |
| `restart` | `-n`, `-f` | non | oui | oui |
| `config` | `-n` | non | non | oui |

- **Usage de R7** : chaque requête porte le paquet d'origine. `Decider` doit l'autoriser avant
  l'examen de la commande. **Interprétation à confirmer avec l'assistant.**
- **Contrat** : `Moniteur_Noyau.Traiter`, une autorisation implique toutes les conditions.
- **Essais** : C01 à C09, A01 à A04, N01. Mutation X5 détectée.
- **Limite** : le rôle et le client sont fournis par l'appelant ; l'authentification est hors portée.

## M3 : file d'audit
- **Structure** : tableau circulaire de 256 entrées, indice de tête et taille. Ajout et
  extraction en temps constant.
- **Débordement** : la plus ancienne entrée est écrasée, `Perdues` augmente et les numéros de
  séquence montrent le trou.
- **Choix** : refuser toute requête quand la file est pleine garderait les anciennes traces,
  mais permettrait de bloquer le service en remplissant la file. Contrepartie acceptée : un
  attaquant peut pousser d'anciennes entrées dehors, mais pas sans laisser de trace.
- **Invariant** : `Total = Taille + Perdues + Extraites`, tant que `Total` n'a pas atteint 2^62.
- **Essais** : Q01 à Q04, 10 000 décisions par `harnais.py`. Mutation X3 détectée.

## M4 : limite de débit
- **Algorithme** : fenêtre glissante. Chaque client a 10 échéances triées ; une requête admise
  à T remplace la plus ancienne par T + 1 s.
- **Choix** : la limite passe avant la validation, donc les requêtes invalides comptent aussi.
  Les requêtes refusées pour débit ne consomment pas de place.
- **Horloge** : un recul est refusé (`Refus_Horloge`). L'appelant doit fournir une horloge monotone.
- **Essais** : T01 à T06, 1000 requêtes dans une seconde. Mutations X4 et X6 détectées.
- **Limite** : 16 clients, table fixe.

## M5 : preuve
- **Résultat** : 165 obligations, 0 non prouvée, 0 justifiée, niveau 2, aucun `pragma Assume`.
  `No_Allocators` est actif dans `gpr/restrictions.adc`.
- **Échec 1** (`echec_1_contrat_validateur.txt`) : `not Entree_Valide (Requete)` non prouvé après
  un refus. Le contrat du laboratoire 3 ne disait rien de la cause d'un refus : un validateur qui
  refuse tout, même `read`, le respectait. Contrat complété ; X1 confirme la correction.
- **Échec 2** (`echec_2_mutation_debit.txt`) : la mutation X4 n'était pas détectée, car la
  fonction `Attendu` servait à la fois de code et de contrat. Une propriété indépendante a été
  ajoutée. Dans ce fichier, X4 s'appelle à tort « onze requêtes » : elle en admet neuf. X2 n'y
  est pas appliquée à cause de fins de ligne Windows, corrigées depuis.
- GNATprove n'a pas fourni de valeurs concrètes pour ces échecs ; `read` est un exemple déduit.
- **Hypothèses** : compilateur et prouveurs corrects ; appelants hors SPARK respectant les
  préconditions (vérifiées à l'exécution par `-gnata`) ; un seul fil d'exécution par instance.

## M6 : état privé
- **SPARK** : `Moniteur` est `limited private`, non initialisé par défaut ; `Initialiser` est requis.
- **C** : type opaque, deux instances statiques, sans `malloc`.
- **Raffinement** : `Restreindre` ne peut que retirer un droit (prouvé). **Interprétation de
  l'énoncé à confirmer.** Ces changements ne sont pas inscrits à l'audit.
- **Essais** : I01, I02, P01, P02.

## M7 : harnais
- **Corpus** : 45 entrées dangereuses, toutes refusées et auditées.
- **Python** : exécute la version SPARK et la version C, puis les compare sur 20 000 lignes aléatoires.
- **C** : vérifie la version C seulement.

## M8 : portabilité

| | Linux (VM SEED) | Windows 11 |
|---|---|---|
| Outils | GNAT 9.4.0, GNATprove 12.1.0 | GNAT 16.1.0, GNATprove 16.1.0 (Alire) |
| Compilation SPARK | Réussie | Réussie, mêmes sources et même projet |
| Preuve, niveau 2, `-j1` | 165/165 en 112 s | 202/202 en 58 s |
| Harnais Ada | 44 essais, 0 échec | 44 essais, 0 échec, sortie identique |
| Harnais C | 45 essais, 0 échec | 45 essais, 0 échec (gcc 16.2.0) |
| Harnais Python, version C | 56 essais, 0 échec | 56 essais, 0 échec |
| Harnais Python, version SPARK et comparaison | 58 essais, 0 échec | **Non exécuté** : `moniteur_cli.exe` bloqué |

- **Écart de 37 obligations** : 36 viennent de la terminaison, que la version 16.1.0 compte et que
  la 12.1.0 ne comptait pas ; la dernière est une vérification d'exécution de plus.
- **Durées** : elles ne comparent pas les systèmes. Les versions, les prouveurs (CVC4 et CVC5) et
  les machines diffèrent (VM à 1 processeur et 2 Go, contre le PC hôte).
- **Blocage** : le Contrôle intelligent des applications de Windows a refusé ce programme non signé
  (erreur 4551). La protection n'a été ni désactivée ni contournée.
- **Ajustement** : fins de ligne LF imposées par `.gitattributes`, car CRLF faisait échouer une mutation.
