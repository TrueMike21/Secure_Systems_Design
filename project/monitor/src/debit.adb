package body Debit
  with SPARK_Mode => On
is
   procedure Initialiser (L : out Limiteur) is
   begin
      L := (Files => (others => (others => 0)));
   end Initialiser;

   procedure Demander
     (L : in out Limiteur; C : in Id_Client; T : in Instant; V : out Verdict)
   is
      Ancienne : constant File := L.Files (C);
   begin
      V := Attendu (L, C, T);
      if V = Admis then
         --  Decalage de 10 cases : cout fixe, aucune allocation
         L.Files (C) := (0 => Ancienne (1), 1 => Ancienne (2),
                         2 => Ancienne (3), 3 => Ancienne (4),
                         4 => Ancienne (5), 5 => Ancienne (6),
                         6 => Ancienne (7), 7 => Ancienne (8),
                         8 => Ancienne (9), 9 => T + Seconde);
      end if;
   end Demander;
end Debit;
