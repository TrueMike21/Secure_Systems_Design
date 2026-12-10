--  Harnais Ada : cas D01-D12 (R7), V01-V05 (M1) et essais du moniteur.
with Ada.Command_Line;
with Ada.Text_IO;    use Ada.Text_IO;
with Types_Communs;  use Types_Communs;
with Audit;          use Audit;
with Commandes;      use Commandes;
with Politique;      use Politique;
with Moniteur_Noyau; use Moniteur_Noyau;

procedure Harnais is
   Echecs : Natural := 0;
   Essais : Natural := 0;

   Client  : constant IPv4 := Adresse (10, 9, 0, 5);
   Serveur : constant IPv4 := Adresse (192, 168, 60, 5);
   Autre_H : constant IPv4 := Adresse (192, 168, 60, 6);

   Permis  : constant Paquet := (Externe, Client, Serveur, TCP, 23, Nouveau);
   Interdit : constant Paquet := (Externe, Client, Serveur, TCP, 80, Nouveau);

   procedure Verifier (Nom : String; OK : Boolean; Detail : String := "") is
   begin
      Essais := Essais + 1;
      if not OK then
         Echecs := Echecs + 1;
      end if;
      Put_Line ((if OK then "OK    " else "ECHEC ") & Nom
                & (if Detail = "" then "" else " | " & Detail));
   end Verifier;

   procedure Cas (Nom : String; P : Paquet; Attendu : Boolean) is
      D : constant Decision := Decider (P);
   begin
      Verifier (Nom, D.Autorise = Attendu,
                (if D.Autorise then "AUTORISE " else "REFUSE ") & D.Motif'Image);
   end Cas;

   A, B  : Moniteur;
   Temps_Courant : Instant := 0;

   --  Une requete par seconde : la limite de debit n'intervient pas
   procedure Requete
     (Nom : String; Texte : String; Qui : Role; P : Paquet; Attendu : Motif)
   is
      R : Motif;
   begin
      Temps_Courant := Temps_Courant + 1_000;
      Traiter (A, Temps_Courant, 1, Qui, P, Texte, R);
      Verifier (Nom, R = Attendu and Derniere (A).Resultat = R, R'Image);
   end Requete;

   Max : constant String (1 .. 256) := (others => 'a');
   R   : Motif;
   E   : Entree;
begin
   Cas ("D01 telnet vers .5", Permis, True);
   Cas ("D02 telnet vers .6", (Externe, Client, Autre_H, TCP, 23, Nouveau), False);
   Cas ("D03 port 80 vers .5", Interdit, False);
   Cas ("D04 UDP 23 vers .5", (Externe, Client, Serveur, UDP, 23, Nouveau), False);
   Cas ("D05 ping entrant", (Externe, Client, Serveur, ICMP_Echo, 0, Nouveau), False);
   Cas ("D06 ping sortant", (Interne, Serveur, Client, ICMP_Echo, 0, Nouveau), True);
   Cas ("D07 telnet sortant", (Interne, Autre_H, Client, TCP, 23, Nouveau), True);
   Cas ("D08 web sortant", (Interne, Autre_H, Client, TCP, 80, Nouveau), False);
   Cas ("D09 retour etabli", (Interne, Serveur, Client, TCP, 40000, Etabli), True);
   Cas ("D10 paquet invalide", (Externe, Client, Serveur, TCP, 23, Invalide), False);
   Cas ("D11 source usurpee", (Externe, Autre_H, Serveur, TCP, 23, Nouveau), False);
   Cas ("D12 usurpation etablie", (Externe, Autre_H, Serveur, TCP, 23, Etabli), False);

   --  Initialisation explicite
   Verifier ("I01 non initialise", not Initialise (A));
   Initialiser (A);
   Initialiser (B);
   Verifier ("I02 initialise", Initialise (A) and Total (Journal_De (A)) = 0);

   Requete ("V01 256 octets", Max, Lecteur, Permis, Refus_Commande);
   Requete ("V02 257 octets", Max & "a", Lecteur, Permis, Refus_Entree_Invalide);
   Requete ("V03 vide", "", Lecteur, Permis, Refus_Entree_Invalide);
   Requete ("V04 injection", "read; cat x", Lecteur, Permis, Refus_Entree_Invalide);

   Requete ("C01 read", "read", Lecteur, Permis, Autorisee);
   Requete ("C02 read -v", "read -v", Lecteur, Permis, Autorisee);
   Requete ("C03 option d'une autre commande", "read -f", Lecteur, Permis, Refus_Option);
   Requete ("C04 deux espaces", "read  -v", Lecteur, Permis, Refus_Option);
   Requete ("C05 espace final", "read ", Lecteur, Permis, Refus_Option);
   Requete ("C06 espace initial", " read", Lecteur, Permis, Refus_Commande);
   Requete ("C07 prefixe", "readx", Lecteur, Permis, Refus_Commande);
   Requete ("C08 majuscules", "READ", Lecteur, Permis, Refus_Commande);
   Requete ("C09 deux options", "restart -n -f", Operateur, Permis, Refus_Option);

   Requete ("A01 restart lecteur", "restart", Lecteur, Permis, Refus_Role);
   Requete ("A02 restart operateur", "restart -n", Operateur, Permis, Autorisee);
   Requete ("A03 config operateur", "config", Operateur, Permis, Refus_Role);
   Requete ("A04 config administrateur", "config", Administrateur, Permis, Autorisee);
   Requete ("N01 reseau interdit", "read", Administrateur, Interdit, Refus_Reseau);

   --  Deux instances independantes, puis raffinement de la politique
   Restreindre (A, Operateur, Redemarrer);
   Requete ("P01 droit retire dans A", "restart", Operateur, Permis, Refus_Role);
   Traiter (B, 0, 1, Operateur, Permis, "restart", R);
   Verifier ("P02 B inchange", R = Autorisee and Total (Journal_De (B)) = 1, R'Image);

   --  Debit : 10 admises, la 11e refusee, un autre client non touche
   Initialiser (B);
   for I in 1 .. 10 loop
      Traiter (B, 5_000 + Instant (I), 2, Lecteur, Permis, "read", R);
      exit when R /= Autorisee;
   end loop;
   Verifier ("T01 dix requetes", R = Autorisee, R'Image);
   Traiter (B, 5_999, 2, Lecteur, Permis, "read", R);
   Verifier ("T02 onzieme", R = Refus_Debit and Derniere (B).Resultat = Refus_Debit, R'Image);
   Traiter (B, 5_999, 3, Lecteur, Permis, "read", R);
   Verifier ("T03 autre client", R = Autorisee, R'Image);
   Traiter (B, 6_000, 2, Lecteur, Permis, "read", R);
   Verifier ("T04 999 ms apres la premiere", R = Refus_Debit, R'Image);
   Traiter (B, 6_001, 2, Lecteur, Permis, "read", R);
   Verifier ("T05 1000 ms apres la premiere", R = Autorisee, R'Image);
   Traiter (B, 1_000, 2, Lecteur, Permis, "read", R);
   Verifier ("T06 horloge qui recule", R = Refus_Horloge, R'Image);

   --  Audit : 300 decisions dans 256 places
   Initialiser (B);
   for I in 1 .. 300 loop
      Traiter (B, Instant (I) * 1_000, 1, Lecteur, Permis, "read", R);
   end loop;
   Verifier ("Q01 file pleine", Taille (Journal_De (B)) = 256);
   Verifier ("Q02 pertes comptees",
             Total (Journal_De (B)) = 300 and Perdues (Journal_De (B)) = 44);
   Extraire_Audit (B, E);
   Verifier ("Q03 plus ancienne = 45", E.Numero = 45, E.Numero'Image);
   Verifier ("Q04 extraction comptee",
             Taille (Journal_De (B)) = 255 and Extraites (Journal_De (B)) = 1);

   Put_Line ("Essais :" & Essais'Image & "  Echecs :" & Echecs'Image);
   if Echecs > 0 then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Harnais;
