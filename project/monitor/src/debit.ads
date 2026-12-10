--  Limite de 10 requetes par seconde et par client (M4), fenetre glissante.
--  Chaque client a 10 echeances, de la plus proche a la plus lointaine.
--  Une requete admise a l'instant T consomme la premiere et ajoute T + 1 s :
--  la onzieme requete attend donc une seconde apres la premiere.
with Types_Communs; use Types_Communs;

package Debit
  with SPARK_Mode => On
is
   Max_Requetes : constant := 10;
   type Rang is range 0 .. Max_Requetes - 1;

   type Verdict is (Admis, Depasse, Recul);

   type Limiteur is private;

   --  Instant a partir duquel la K-ieme place du client se libere
   function Echeance (L : Limiteur; C : Id_Client; K : Rang) return Temps;

   function Coherent (L : Limiteur) return Boolean is
     (for all C in Id_Client =>
        (for all K in Rang range 0 .. Rang'Last - 1 =>
           Echeance (L, C, K) <= Echeance (L, C, K + 1)));

   --  Une horloge qui recule est refusee plutot que de rouvrir la fenetre
   function Attendu (L : Limiteur; C : Id_Client; T : Instant) return Verdict is
     (if Echeance (L, C, Rang'Last) > T + Seconde then Recul
      elsif Echeance (L, C, 0) > T then Depasse
      else Admis);

   procedure Initialiser (L : out Limiteur)
   with
     Global => null,
     Post   => Coherent (L)
               and then (for all C in Id_Client =>
                           (for all K in Rang => Echeance (L, C, K) = 0));

   procedure Demander
     (L : in out Limiteur; C : in Id_Client; T : in Instant; V : out Verdict)
   with
     Global => null,
     Pre    => Coherent (L),
     Post   =>
       Coherent (L)
       and then V = Attendu (L'Old, C, T)

       --  Enonce independant d'Attendu (mutations X4 et X6) : hors recul de
       --  l'horloge, on admet si et seulement si une des 10 places est libre
       and then (V = Recul) = (T < Echeance (L'Old, C, Rang'Last) - Seconde)
       and then (if V /= Recul then
                   (V = Admis) =
                     (for some K in Rang => Echeance (L'Old, C, K) <= T))
       and then
         (for all X in Id_Client =>
            (if X /= C or V /= Admis then
               (for all K in Rang => Echeance (L, X, K) = Echeance (L'Old, X, K))))
       and then
         (if V = Admis then
             Echeance (L, C, Rang'Last) = T + Seconde
             and then (for all K in Rang range 0 .. Rang'Last - 1 =>
                         Echeance (L, C, K) = Echeance (L'Old, C, K + 1)));

private
   type File is array (Rang) of Temps;
   type Table is array (Id_Client) of File;
   type Limiteur is record
      Files : Table := (others => (others => 0));
   end record;

   function Echeance (L : Limiteur; C : Id_Client; K : Rang) return Temps is
     (L.Files (C) (K));
end Debit;
