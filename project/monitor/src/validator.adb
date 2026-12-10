package body Validator
  with SPARK_Mode => On
is
   procedure Validate_Input
     (Raw_Input : in  String;
      Sanitized : out Safe_Buffer;
      Out_Len   : out Buffer_Length;
      Is_Valid  : out Boolean)
   is
   begin
      -- Full initialization required for clean Flow Analysis (E2)
      Sanitized := (others => ASCII.NUL);
      Out_Len   := 0;
      Is_Valid  := False;

      -- 1. Reject empty or overly long inputs (prevents buffer overflow)
      if Raw_Input'Length = 0 or else Raw_Input'Length > Max_Length then
         return;
      end if;

      -- 2. Verify every character belongs to the admissible set
      for I in 1 .. Raw_Input'Length loop
         if not Is_Valid_Char (Raw_Input (I)) then
            -- Reset output and reject immediately on bad character
            Sanitized := (others => ASCII.NUL);
            Out_Len   := 0;
            Is_Valid  := False;
            return;
         end if;

         Sanitized (I) := Raw_Input (I);

         -- Loop invariant required to discharge E4 and E7 in prove mode
         pragma Loop_Invariant
           (for all K in 1 .. I =>
              Is_Valid_Char (Sanitized (K)) and then
              Sanitized (K) = Raw_Input (K));
      end loop;

      Out_Len  := Raw_Input'Length;
      Is_Valid := True;
   end Validate_Input;

end Validator;