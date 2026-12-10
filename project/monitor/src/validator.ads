package Validator
  with SPARK_Mode => On
is
   -- 1. Constrained Subtypes (E3): bounded length and constrained index
   Max_Length : constant := 256;  --  M1 (64 au lab 3)
   subtype Buffer_Index  is Positive range 1 .. Max_Length;
   subtype Buffer_Length is Natural  range 0 .. Max_Length;
   subtype Safe_Buffer   is String (Buffer_Index);

   -- 2. Subtype Predicate (E3): admissible character set (whitelisting)
   -- Rejects shell metacharacters (;, |, &, $, `, etc.) and format specifiers (%)
   subtype Admissible_Char is Character
     with Static_Predicate =>
       Admissible_Char in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' | '-' | '.' | ' ';  --  espace ajoute pour M2

   -- Helper expression function for contracts and validation
   function Is_Valid_Char (C : Character) return Boolean is
     (C in Admissible_Char);

   -- 3. Validation Subprogram with Flow (E2), Integrity (E3), & Functional (E7) Contracts
   procedure Validate_Input
     (Raw_Input : in  String;
      Sanitized : out Safe_Buffer;
      Out_Len   : out Buffer_Length;
      Is_Valid  : out Boolean)
   with
     Global  => null,
     Depends => (Sanitized => Raw_Input,
                 Out_Len   => Raw_Input,
                 Is_Valid  => Raw_Input),
     Pre     => Raw_Input'First = 1,
     Post    =>
       (if Is_Valid then
          -- E3 & E7 (Bonus): Accepted input fits in buffer and strictly obeys policy
          Raw_Input'Length in 1 .. Max_Length and then
          Out_Len = Raw_Input'Length and then
          (for all I in 1 .. Out_Len =>
             Is_Valid_Char (Sanitized (I)) and then
             Sanitized (I) = Raw_Input (I))
        else
          -- M5 : un refus doit avoir une cause (contrat incomplet au lab 3)
          (Raw_Input'Length not in 1 .. Max_Length or else
             (for some I in Raw_Input'Range =>
                not Is_Valid_Char (Raw_Input (I)))) and then
          -- Rejected input leaves buffer cleared with zero length
          Out_Len = 0 and then
          (for all I in Buffer_Index => Sanitized (I) = ASCII.NUL));

end Validator;