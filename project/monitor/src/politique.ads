--  Fonction de decision de la politique de filtrage (R7).
--  Les numeros P1 a P6 renvoient a network/firewall/politique.md.
package Politique
  with SPARK_Mode => On
is
   type IPv4 is mod 2 ** 32;

   function Adresse (A, B, C, D : IPv4) return IPv4 is
     (A * 16#1000000# + B * 16#10000# + C * 16#100# + D)
   with Pre => A <= 255 and B <= 255 and C <= 255 and D <= 255;

   type Interface_Entree is (Externe, Interne);
   type Protocole is (TCP, UDP, ICMP_Echo, Autre);
   type Etat_Connexion is (Nouveau, Etabli, Lie, Invalide);
   subtype Port is Natural range 0 .. 65_535;

   type Paquet is record
      Entree      : Interface_Entree;
      Source      : IPv4;
      Destination : IPv4;
      Proto       : Protocole;
      Port_Dest   : Port;
      Etat        : Etat_Connexion;
   end record;

   --  Propriete qui justifie la decision (pour la journalisation, P7)
   type Regle is (P1_Defaut, P2_Usurpation, P3_Invalide,
                  P4_Retour, P5_Entrant, P6_Sortant);

   type Decision is record
      Autorise : Boolean;
      Motif    : Regle;
   end record;

   function Reseau_Externe (A : IPv4) return Boolean is
     (A in Adresse (10, 9, 0, 0) .. Adresse (10, 9, 0, 255));

   function Reseau_Interne (A : IPv4) return Boolean is
     (A in Adresse (192, 168, 60, 0) .. Adresse (192, 168, 60, 255));

   --  P2 : la source doit correspondre a l'interface d'entree
   function Source_Coherente (P : Paquet) return Boolean is
     (case P.Entree is
         when Externe => Reseau_Externe (P.Source),
         when Interne => Reseau_Interne (P.Source));

   function Traverse (P : Paquet) return Boolean is
     (case P.Entree is
         when Externe => Reseau_Interne (P.Destination),
         when Interne => Reseau_Externe (P.Destination));

   --  P4
   function Retour_Permis (P : Paquet) return Boolean is
     (P.Etat in Etabli | Lie);

   --  P5
   function Entrant_Permis (P : Paquet) return Boolean is
     (P.Etat = Nouveau
      and then P.Entree = Externe
      and then P.Destination = Adresse (192, 168, 60, 5)
      and then P.Proto = TCP
      and then P.Port_Dest = 23);

   --  P6
   function Sortant_Permis (P : Paquet) return Boolean is
     (P.Etat = Nouveau
      and then P.Entree = Interne
      and then (P.Proto = ICMP_Echo
                or else (P.Proto = TCP and then P.Port_Dest = 23)));

   --  Ce que la politique autorise ; tout le reste est refuse (P1)
   function Dans_Politique (P : Paquet) return Boolean is
     (Source_Coherente (P)
      and then Traverse (P)
      and then (Retour_Permis (P)
                or else Entrant_Permis (P)
                or else Sortant_Permis (P)));

   function Decider (P : Paquet) return Decision
   with
     Global => null,
     Post   =>
       Decider'Result.Autorise = Dans_Politique (P)
       and then (Decider'Result.Autorise =
                   (Decider'Result.Motif in
                      P4_Retour | P5_Entrant | P6_Sortant))
       and then (if not Source_Coherente (P)
                 then Decider'Result.Motif = P2_Usurpation);

end Politique;
