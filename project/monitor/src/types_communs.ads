--  Types partages par l'audit, le limiteur de debit et le moniteur.
package Types_Communs
  with SPARK_Mode => On
is
   --  Temps en millisecondes, fourni par une horloge monotone
   type Temps is range 0 .. 2 ** 62;

   Seconde : constant Temps := 1_000;

   --  Marge d'une seconde : Instant + Seconde ne deborde jamais
   subtype Instant is Temps range 0 .. Temps'Last - Seconde;

   --  Table de clients fixe : aucune allocation dynamique
   type Id_Client is range 1 .. 16;

   type Compteur is range 0 .. 2 ** 62;

   --  Increment sature : un compteur ne revient jamais a zero
   function Suivant (C : Compteur) return Compteur is
     (if C < Compteur'Last then C + 1 else C);
end Types_Communs;
