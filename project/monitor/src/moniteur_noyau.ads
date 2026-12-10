--  Moniteur de politique (M1 a M6).
--  Ordre : debit (M4), validation (M1), decision reseau (R7), commande,
--  option, role (M2). Chaque decision est inscrite a l'audit (M3).
with Types_Communs; use Types_Communs;
with Audit;         use Audit;
with Commandes;     use Commandes;
with Debit;
with Politique;
with Validator;

package Moniteur_Noyau
  with SPARK_Mode => On
is
   pragma Unevaluated_Use_Of_Old (Allow);

   --  Etat prive ; limited : une instance ne peut pas etre copiee
   type Moniteur is limited private
   with Default_Initial_Condition => not Initialise (Moniteur);

   function Initialise (M : Moniteur) return Boolean;
   function Droit
     (M : Moniteur; Qui : Role; C : Commande_Connue) return Boolean;
   function Journal_De  (M : Moniteur) return Journal;
   function Limiteur_De (M : Moniteur) return Debit.Limiteur;

   function Droit_Initial (Qui : Role; C : Commande_Connue) return Boolean is
     (case Qui is
         when Lecteur        => C in Lire | Etat,
         when Operateur      => C in Lire | Etat | Redemarrer,
         when Administrateur => True);

   --  M1 : longueur de 1 a 256 et jeu de caracteres admissible
   function Entree_Valide (Requete : String) return Boolean is
     (Requete'Length in 1 .. Validator.Max_Length
      and then (for all I in Requete'Range =>
                  Validator.Is_Valid_Char (Requete (I))));

   procedure Initialiser (M : out Moniteur)
   with
     Global => null,
     Post   =>
       Initialise (M)
       and then Taille (Journal_De (M)) = 0
       and then Total (Journal_De (M)) = 0
       and then (for all Q in Role =>
                   (for all C in Commande_Connue =>
                      Droit (M, Q, C) = Droit_Initial (Q, C)));

   procedure Traiter
     (M        : in out Moniteur;
      Moment   : in     Instant;
      Client   : in     Id_Client;
      Qui      : in     Role;
      Origine  : in     Politique.Paquet;
      Requete  : in     String;
      Resultat :    out Motif)
   with
     Global => null,
     Pre    => Initialise (M) and then Requete'First = 1,
     Post   =>
       Initialise (M)

       --  M3 : la decision est la derniere entree de l'audit
       and then Total (Journal_De (M)) = Suivant (Total (Journal_De (M)'Old))
       and then Taille (Journal_De (M)) >= 1
       and then Derniere (M).Resultat = Resultat
       and then Derniere (M).Moment = Moment
       and then Derniere (M).Client = Client
       and then Derniere (M).Qui = Qui

       --  M4 : les refus de debit sont exactement ceux du limiteur
       and then (Resultat = Refus_Debit) =
                  (Debit.Attendu (Limiteur_De (M)'Old, Client, Moment)
                   in Debit.Depasse)
       and then (Resultat = Refus_Horloge) =
                  (Debit.Attendu (Limiteur_De (M)'Old, Client, Moment)
                   in Debit.Recul)

       --  Refus par defaut : une autorisation exige toutes les conditions
       and then
         (if Resultat = Autorisee then
             Entree_Valide (Requete)
             and then Politique.Dans_Politique (Origine)
             and then Derniere (M).Commande in Commande_Connue
             and then Commence (Requete, Derniere (M).Commande)
             and then (for some O in Choix_Option =>
                         Option_Permise (Derniere (M).Commande, O)
                         and then Suivie_De
                                    (Requete, Derniere (M).Commande, O))
             and then Droit (M, Qui, Derniere (M).Commande))

       --  Chaque refus a la cause annoncee
       and then (if Resultat = Refus_Entree_Invalide
                 then not Entree_Valide (Requete))
       and then (if Resultat = Refus_Reseau
                 then not Politique.Dans_Politique (Origine))
       and then (if Resultat = Refus_Commande
                 then (for all C in Commande_Connue =>
                         not Commence (Requete, C)))
       and then (if Resultat = Refus_Role
                 then Derniere (M).Commande in Commande_Connue
                      and then not Droit (M, Qui, Derniere (M).Commande))

       --  Traiter une requete ne change jamais les droits
       and then (for all Q in Role =>
                   (for all C in Commande_Connue =>
                      Droit (M, Q, C) = Droits_De (M)'Old (Q, C)));

   --  M6, raffinement : un changement de politique ne peut que retirer un
   --  droit. Ce qui est autorise ensuite l'etait deja avant.
   procedure Restreindre
     (M : in out Moniteur; Qui : in Role; C : in Commande_Connue)
   with
     Global => null,
     Pre    => Initialise (M),
     Post   =>
       Initialise (M)
       and then Journal_De (M) = Journal_De (M)'Old
       and then (for all Q in Role =>
                   (for all X in Commande_Connue =>
                      Droit (M, Q, X) =
                        (Droits_De (M)'Old (Q, X)
                         and not (Q = Qui and X = C))));

   procedure Extraire_Audit (M : in out Moniteur; E : out Entree)
   with
     Global => null,
     Pre    => Initialise (M) and then Taille (Journal_De (M)) > 0,
     Post   =>
       Initialise (M)
       and then E = Element (Journal_De (M)'Old, 1)
       and then Taille (Journal_De (M)) = Taille (Journal_De (M)'Old) - 1;

   type Matrice is array (Role, Commande_Connue) of Boolean;
   function Droits_De (M : Moniteur) return Matrice;

   function Derniere (M : Moniteur) return Entree is
     (Element (Journal_De (M), Taille (Journal_De (M))))
   with Pre => Taille (Journal_De (M)) >= 1;

private
   type Moniteur is limited record
      Pret     : Boolean := False;
      Droits   : Matrice := (others => (others => False));
      Registre : Journal;
      Limites  : Debit.Limiteur;
   end record;

   function Initialise (M : Moniteur) return Boolean is
     (M.Pret and then Coherent (M.Registre)
      and then Debit.Coherent (M.Limites));

   function Droits_De (M : Moniteur) return Matrice is (M.Droits);

   function Droit
     (M : Moniteur; Qui : Role; C : Commande_Connue) return Boolean is
     (M.Droits (Qui, C));

   function Journal_De  (M : Moniteur) return Journal is (M.Registre);
   function Limiteur_De (M : Moniteur) return Debit.Limiteur is (M.Limites);
end Moniteur_Noyau;
