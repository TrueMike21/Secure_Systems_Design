--  Acces au moniteur ligne par ligne, pour harnais.py (hors SPARK).
--  R inst temps client role origine hexa   -> motif
--  D inst role commande                    -> OK        (retire un droit)
--  X inst                                  -> numero temps client role motif
--  S inst                                  -> taille total perdues extraites
--  inst : 1 ou 2 ; origine : ok, port80, usurpe, invalide ; hexa vide : "-"
with Ada.Text_IO;    use Ada.Text_IO;
with Types_Communs;  use Types_Communs;
with Audit;          use Audit;
with Commandes;      use Commandes;
with Politique;      use Politique;
with Moniteur_Noyau; use Moniteur_Noyau;

procedure Moniteur_CLI is
   M : array (1 .. 2) of Moniteur;

   Client  : constant IPv4 := Adresse (10, 9, 0, 5);
   Serveur : constant IPv4 := Adresse (192, 168, 60, 5);

   function Origine (Nom : String) return Paquet is
     (if Nom = "ok" then (Externe, Client, Serveur, TCP, 23, Nouveau)
      elsif Nom = "port80" then (Externe, Client, Serveur, TCP, 80, Nouveau)
      elsif Nom = "usurpe" then (Externe, Serveur, Serveur, TCP, 23, Nouveau)
      elsif Nom = "invalide" then (Externe, Client, Serveur, TCP, 23, Invalide)
      else raise Constraint_Error);

   function Decoder (H : String) return String is
      S : String (1 .. H'Length / 2);
   begin
      if H = "-" then
         return "";
      elsif H'Length mod 2 /= 0 then
         raise Constraint_Error;
      end if;
      for I in S'Range loop
         S (I) := Character'Val
           (Integer'Value ("16#" & H (H'First + 2 * I - 2 .. H'First + 2 * I - 1)
                           & "#"));
      end loop;
      return S;
   end Decoder;

   --  'Image sans l'espace initial des nombres
   function Net (S : String) return String is
     (if S (S'First) = ' ' then S (S'First + 1 .. S'Last) else S);

   procedure Executer (L : String) is
      Pos : Positive := L'First;

      function Mot return String is
         Debut : constant Positive := Pos;
      begin
         while Pos <= L'Last and then L (Pos) /= ' ' loop
            Pos := Pos + 1;
         end loop;
         Pos := Pos + 1;
         return L (Debut .. Pos - 2);
      end Mot;

      Action : constant String  := Mot;
      N      : constant Integer := Integer'Value (Mot);
   begin
      if Action = "R" then
         declare
            T : constant Instant   := Instant'Value (Mot);
            C : constant Id_Client := Id_Client'Value (Mot);
            Q : constant Role      := Role'Value (Mot);
            P : constant Paquet    := Origine (Mot);
            R : Motif;
         begin
            Traiter (M (N), T, C, Q, P, Decoder (Mot), R);
            Put_Line (R'Image);
         end;
      elsif Action = "D" then
         declare
            Q : constant Role            := Role'Value (Mot);
            C : constant Commande_Connue := Commande_Connue'Value (Mot);
         begin
            Restreindre (M (N), Q, C);
            Put_Line ("OK");
         end;
      elsif Action = "X" then
         if Taille (Journal_De (M (N))) = 0 then
            Put_Line ("VIDE");
         else
            declare
               E : Entree;
            begin
               Extraire_Audit (M (N), E);
               Put_Line (Net (E.Numero'Image) & E.Moment'Image & E.Client'Image
                         & " " & E.Qui'Image & " " & E.Resultat'Image);
            end;
         end if;
      elsif Action = "S" then
         Put_Line (Net (Taille (Journal_De (M (N)))'Image)
                   & Total (Journal_De (M (N)))'Image
                   & Perdues (Journal_De (M (N)))'Image
                   & Extraites (Journal_De (M (N)))'Image);
      else
         Put_Line ("ERREUR");
      end if;
   exception
      when Constraint_Error => Put_Line ("ERREUR");
   end Executer;
begin
   for I in M'Range loop
      Initialiser (M (I));
   end loop;
   while not End_Of_File loop
      Executer (Get_Line);
      Flush;
   end loop;
end Moniteur_CLI;
