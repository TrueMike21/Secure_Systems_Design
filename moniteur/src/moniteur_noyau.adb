with Validator;

package body Moniteur_Noyau
  with SPARK_Mode => On
is
   procedure Traiter (Requete : in String; Resultat : out Statut) is
      Tampon   : Validator.Safe_Buffer;
      Longueur : Validator.Buffer_Length;
      Valide   : Boolean;
   begin
      Validator.Validate_Input (Requete, Tampon, Longueur, Valide);
      if not Valide then
         Resultat := Refus_Entree_Invalide;
      else
         --  A faire (M2) : analyser Tampon (1 .. Longueur)
         pragma Assert (Longueur > 0 and Tampon (1) = Requete (1));
         Resultat := Refus_Hors_Liste;
      end if;
   end Traiter;
end Moniteur_Noyau;
