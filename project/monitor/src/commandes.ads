--  Liste blanche des commandes et des options, droits par role (M2).
--  Grammaire : commande [option], separees par exactement un espace.
package Commandes
  with SPARK_Mode => On
is
   type Role is (Lecteur, Operateur, Administrateur);

   type Commande is (Inconnue, Lire, Etat, Redemarrer, Configurer);
   subtype Commande_Connue is Commande range Lire .. Configurer;

   type Choix_Option is (Aucune, Detail, Simulation, Force);
   subtype Option_Ecrite is Choix_Option range Detail .. Force;

   function Nom (C : Commande_Connue) return String is
     (case C is
         when Lire       => "read",
         when Etat       => "status",
         when Redemarrer => "restart",
         when Configurer => "config")
   with Post => Nom'Result'First = 1 and Nom'Result'Length in 1 .. 8;

   function Texte (O : Option_Ecrite) return String is
     (case O is
         when Detail     => "-v",
         when Simulation => "-n",
         when Force      => "-f")
   with Post => Texte'Result'First = 1 and Texte'Result'Length = 2;

   --  Liste blanche des options de chaque commande
   function Option_Permise
     (C : Commande_Connue; O : Choix_Option) return Boolean is
     (case C is
         when Lire       => O in Aucune | Detail,
         when Etat       => O in Aucune | Detail,
         when Redemarrer => O in Aucune | Simulation | Force,
         when Configurer => O in Aucune | Simulation);

   --  Le premier mot de la ligne est exactement le nom de C
   function Commence (Ligne : String; C : Commande_Connue) return Boolean is
     (Ligne'Length >= Nom (C)'Length
      and then Ligne (Ligne'First .. Nom (C)'Length) = Nom (C)
      and then (Ligne'Length = Nom (C)'Length
                or else Ligne (Nom (C)'Length + 1) = ' '))
   with Pre => Ligne'First = 1;

   --  Ce qui suit le nom de C est exactement l'option O
   function Suivie_De
     (Ligne : String; C : Commande_Connue; O : Choix_Option) return Boolean is
     (if O = Aucune then Ligne'Length = Nom (C)'Length
      else Ligne'Length = Nom (C)'Length + 3
           and then Ligne (Nom (C)'Length + 2 .. Ligne'Last) = Texte (O))
   with Pre => Ligne'First = 1 and then Commence (Ligne, C);

   procedure Chercher_Commande (Ligne : in String; C : out Commande)
   with
     Global => null,
     Pre    => Ligne'First = 1,
     Post   =>
       (if C in Commande_Connue then Commence (Ligne, C)
        else (for all X in Commande_Connue => not Commence (Ligne, X)));

   procedure Chercher_Option
     (Ligne   : in  String;
      C       : in  Commande_Connue;
      O       : out Choix_Option;
      Trouvee : out Boolean)
   with
     Global => null,
     Pre    => Ligne'First = 1 and then Commence (Ligne, C),
     Post   =>
       (if Trouvee then Suivie_De (Ligne, C, O)
        else (for all X in Choix_Option => not Suivie_De (Ligne, C, X)));
end Commandes;
