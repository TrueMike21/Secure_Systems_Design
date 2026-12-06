with Ada.Command_Line;
with Ada.Text_IO;    use Ada.Text_IO;
with Politique;      use Politique;
with Moniteur_Noyau; use Moniteur_Noyau;

procedure Harnais is
   Echecs : Natural := 0;

   Client  : constant IPv4 := Adresse (10, 9, 0, 5);
   Serveur : constant IPv4 := Adresse (192, 168, 60, 5);
   Autre_H : constant IPv4 := Adresse (192, 168, 60, 6);

   procedure Cas (Nom : String; P : Paquet; Attendu : Boolean) is
      D  : constant Decision := Decider (P);
      OK : constant Boolean := D.Autorise = Attendu;
   begin
      if not OK then
         Echecs := Echecs + 1;
      end if;
      Put_Line ((if OK then "OK    " else "ECHEC ") & Nom & " | "
                & (if D.Autorise then "AUTORISE " else "REFUSE ")
                & D.Motif'Image);
   end Cas;

   procedure Requete (Nom : String; Texte : String; Attendu : Statut) is
      R : Statut;
   begin
      Traiter (Texte, R);
      if R /= Attendu then
         Echecs := Echecs + 1;
      end if;
      Put_Line ((if R = Attendu then "OK    " else "ECHEC ") & Nom & " | "
                & R'Image);
   end Requete;

   Max   : constant String (1 .. 256) := (others => 'a');
begin
   Cas ("D01 telnet vers .5", (Externe, Client, Serveur, TCP, 23, Nouveau), True);
   Cas ("D02 telnet vers .6", (Externe, Client, Autre_H, TCP, 23, Nouveau), False);
   Cas ("D03 port 80 vers .5", (Externe, Client, Serveur, TCP, 80, Nouveau), False);
   Cas ("D04 UDP 23 vers .5", (Externe, Client, Serveur, UDP, 23, Nouveau), False);
   Cas ("D05 ping entrant", (Externe, Client, Serveur, ICMP_Echo, 0, Nouveau), False);
   Cas ("D06 ping sortant", (Interne, Serveur, Client, ICMP_Echo, 0, Nouveau), True);
   Cas ("D07 telnet sortant", (Interne, Autre_H, Client, TCP, 23, Nouveau), True);
   Cas ("D08 web sortant", (Interne, Autre_H, Client, TCP, 80, Nouveau), False);
   Cas ("D09 retour etabli", (Interne, Serveur, Client, TCP, 40000, Etabli), True);
   Cas ("D10 paquet invalide", (Externe, Client, Serveur, TCP, 23, Invalide), False);
   Cas ("D11 source usurpee", (Externe, Autre_H, Serveur, TCP, 23, Nouveau), False);
   Cas ("D12 usurpation etablie", (Externe, Autre_H, Serveur, TCP, 23, Etabli), False);

   Requete ("V01 256 octets", Max, Refus_Hors_Liste);
   Requete ("V02 257 octets", Max & "a", Refus_Entree_Invalide);
   Requete ("V03 avec espace", "read log -v", Refus_Hors_Liste);
   Requete ("V04 vide", "", Refus_Entree_Invalide);
   Requete ("V05 injection", "read; cat x", Refus_Entree_Invalide);

   Put_Line ("Echecs :" & Echecs'Image);
   if Echecs > 0 then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Harnais;
