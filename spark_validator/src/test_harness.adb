with Ada.Text_IO; use Ada.Text_IO;
with Validator;   use Validator;

procedure Test_Harness is
   procedure Run_Case (Id : String; Input : String) is
      Buf   : Safe_Buffer;
      Len   : Buffer_Length;
      Valid : Boolean;
   begin
      Validate_Input (Input, Buf, Len, Valid);
      if Valid then
         Put_Line (Id & " | ACCEPTED | Len=" & Len'Image & " | Val=" & Buf (1 .. Len));
      else
         Put_Line (Id & " | REJECTED safely | Len=" & Len'Image);
      end if;
   end Run_Case;

   Long_70 : constant String (1 .. 70) := (others => 'A');
   Max_64  : constant String (1 .. 64) := (others => 'B');
begin
   -- 1-3: Valid normal inputs
   Run_Case ("TC01 (Normal alphanum)",   "user_01");
   Run_Case ("TC02 (Valid filename)",    "report-2026.txt");
   Run_Case ("TC03 (Single char)",       "a");

   -- 4-6: Boundary cases
   Run_Case ("TC04 (Empty string)",      "");
   Run_Case ("TC05 (Exact max len 64)",  Max_64);
   Run_Case ("TC06 (Max len + 1 = 65)",  Max_64 & "C");

   -- 7-12: Out-of-bounds & Corpus Injection Payloads (Labs 1 & 2)
   Run_Case ("TC07 (Buffer overflow 70)", Long_70);
   Run_Case ("TC08 (Command inj ;)",      "file.txt; cat /etc/passwd");
   Run_Case ("TC09 (Pipe inj |)",         "input | sh");
   Run_Case ("TC10 (Subshell inj $())",   "$(whoami)");
   Run_Case ("TC11 (Format string %n)",   "%x%x%x%n");
   Run_Case ("TC12 (Path traversal /)",   "../../etc/shadow");
end Test_Harness;