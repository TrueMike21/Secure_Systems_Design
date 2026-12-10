package body Moniteur_Noyau
  with SPARK_Mode => On
is
   procedure Initialiser (M : out Moniteur) is
   begin
      for Q in Role loop
         for C in Commande_Connue loop
            M.Droits (Q, C) := Droit_Initial (Q, C);
         end loop;
      end loop;
      Vider (M.Registre);
      Debit.Initialiser (M.Limites);
      M.Pret := True;
   end Initialiser;

   --  Validation, reseau, commande, option, role ; ne touche pas a l'etat
   procedure Evaluer
     (Droits   : in  Matrice;
      Qui      : in  Role;
      Origine  : in  Politique.Paquet;
      Requete  : in  String;
      C        : out Commande;
      Regle    : out Politique.Regle;
      Resultat : out Motif)
   with
     Global => null,
     Pre    => Requete'First = 1,
     Post   =>
       Resultat not in Refus_Debit | Refus_Horloge
       and then
         (if Resultat = Autorisee then
             Entree_Valide (Requete)
             and then Politique.Dans_Politique (Origine)
             and then C in Commande_Connue
             and then Commence (Requete, C)
             and then (for some O in Choix_Option =>
                         Option_Permise (C, O)
                         and then Suivie_De (Requete, C, O))
             and then Droits (Qui, C))
       and then (if Resultat = Refus_Entree_Invalide
                 then not Entree_Valide (Requete))
       and then (if Resultat = Refus_Reseau
                 then not Politique.Dans_Politique (Origine))
       and then (if Resultat = Refus_Commande
                 then (for all X in Commande_Connue =>
                         not Commence (Requete, X)))
       and then (if Resultat = Refus_Role
                 then C in Commande_Connue and then not Droits (Qui, C))
   is
      Tampon   : Validator.Safe_Buffer;
      Longueur : Validator.Buffer_Length;
      Valide   : Boolean;
      Reseau   : Politique.Decision;
      O        : Choix_Option;
      Trouvee  : Boolean;
   begin
      C     := Inconnue;
      Regle := Politique.P1_Defaut;

      Validator.Validate_Input (Requete, Tampon, Longueur, Valide);
      if not Valide then
         Resultat := Refus_Entree_Invalide;
         return;
      end if;

      Reseau := Politique.Decider (Origine);
      Regle  := Reseau.Motif;
      if not Reseau.Autorise then
         Resultat := Refus_Reseau;
         return;
      end if;

      --  A partir d'ici, seule la copie validee est lue
      pragma Assert (Tampon (1 .. Longueur) = Requete);
      Chercher_Commande (Tampon (1 .. Longueur), C);
      if C = Inconnue then
         Resultat := Refus_Commande;
         return;
      end if;

      Chercher_Option (Tampon (1 .. Longueur), C, O, Trouvee);
      if not Trouvee or else not Option_Permise (C, O) then
         Resultat := Refus_Option;
      elsif not Droits (Qui, C) then
         Resultat := Refus_Role;
      else
         Resultat := Autorisee;
      end if;
   end Evaluer;

   procedure Traiter
     (M        : in out Moniteur;
      Moment   : in     Instant;
      Client   : in     Id_Client;
      Qui      : in     Role;
      Origine  : in     Politique.Paquet;
      Requete  : in     String;
      Resultat :    out Motif)
   is
      V     : Debit.Verdict;
      C     : Commande        := Inconnue;
      Regle : Politique.Regle := Politique.P1_Defaut;
   begin
      Debit.Demander (M.Limites, Client, Moment, V);
      case V is
         when Debit.Recul   => Resultat := Refus_Horloge;
         when Debit.Depasse => Resultat := Refus_Debit;
         when Debit.Admis   =>
            Evaluer (M.Droits, Qui, Origine, Requete, C, Regle, Resultat);
      end case;

      Ajouter (M.Registre,
               (Numero   => 0,
                Moment   => Moment,
                Client   => Client,
                Qui      => Qui,
                Commande => C,
                Regle    => Regle,
                Resultat => Resultat));
   end Traiter;

   procedure Restreindre
     (M : in out Moniteur; Qui : in Role; C : in Commande_Connue) is
   begin
      M.Droits (Qui, C) := False;
   end Restreindre;

   procedure Extraire_Audit (M : in out Moniteur; E : out Entree) is
   begin
      Extraire (M.Registre, E);
   end Extraire_Audit;
end Moniteur_Noyau;
