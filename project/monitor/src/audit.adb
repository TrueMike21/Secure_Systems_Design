package body Audit
  with SPARK_Mode => On
is
   procedure Vider (J : out Journal) is
   begin
      J := (others => <>);
   end Vider;

   procedure Ajouter (J : in out Journal; E : in Entree) is
      Nouvelle : Entree := E;
   begin
      J.Nb_Total      := Suivant (J.Nb_Total);
      Nouvelle.Numero := J.Nb_Total;

      if J.Occupe < Capacite then
         J.Occupe := J.Occupe + 1;
         J.Donnees (Place (J.Tete, J.Occupe)) := Nouvelle;
      else
         --  File pleine : la tete (la plus ancienne) est ecrasee et comptee
         J.Donnees (J.Tete) := Nouvelle;
         J.Tete             := Place (J.Tete, 2);
         J.Nb_Perdues       := Suivant (J.Nb_Perdues);
      end if;
   end Ajouter;

   procedure Extraire (J : in out Journal; E : out Entree) is
   begin
      E              := J.Donnees (J.Tete);
      J.Tete         := Place (J.Tete, 2);
      J.Occupe       := J.Occupe - 1;
      J.Nb_Extraites := Suivant (J.Nb_Extraites);
   end Extraire;
end Audit;
