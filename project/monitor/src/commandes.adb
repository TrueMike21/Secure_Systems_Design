package body Commandes
  with SPARK_Mode => On
is
   procedure Chercher_Commande (Ligne : in String; C : out Commande) is
   begin
      C := Inconnue;
      for X in Commande_Connue loop
         if Commence (Ligne, X) then
            C := X;
            return;
         end if;
         pragma Loop_Invariant
           (C = Inconnue
            and then (for all Y in Commande_Connue'First .. X =>
                        not Commence (Ligne, Y)));
      end loop;
   end Chercher_Commande;

   procedure Chercher_Option
     (Ligne   : in  String;
      C       : in  Commande_Connue;
      O       : out Choix_Option;
      Trouvee : out Boolean) is
   begin
      O       := Aucune;
      Trouvee := False;
      for X in Choix_Option loop
         if Suivie_De (Ligne, C, X) then
            O       := X;
            Trouvee := True;
            return;
         end if;
         pragma Loop_Invariant
           (not Trouvee
            and then (for all Y in Choix_Option'First .. X =>
                        not Suivie_De (Ligne, C, Y)));
      end loop;
   end Chercher_Option;
end Commandes;
