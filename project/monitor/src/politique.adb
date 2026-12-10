package body Politique
  with SPARK_Mode => On
is
   function Decider (P : Paquet) return Decision is
   begin
      --  L'ordre compte : les refus explicites passent avant les permissions
      if not Source_Coherente (P) then
         return (False, P2_Usurpation);
      elsif P.Etat = Invalide then
         return (False, P3_Invalide);
      elsif not Traverse (P) then
         return (False, P1_Defaut);
      elsif Retour_Permis (P) then
         return (True, P4_Retour);
      elsif Entrant_Permis (P) then
         return (True, P5_Entrant);
      elsif Sortant_Permis (P) then
         return (True, P6_Sortant);
      else
         return (False, P1_Defaut);
      end if;
   end Decider;
end Politique;
