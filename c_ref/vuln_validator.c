#include <stdio.h>
#include <string.h>

#define MAX_LEN 64
/* Routine C vulnérable de référence (non corrigée, conformément à la section 2.3) :
   1. Utilise strcpy sans vérification préalable de la borne avant copie dans un tampon de pile
   2. Ne filtre qu'un sous-ensemble incomplet (ou après copie), exposant aux débordements et injections */
int validate_input_c(const char *raw_input, char *sanitized) {
    char local_buf[MAX_LEN];
    /* VULNÉRABILITÉ 1 (CWE-120) : Copie non bornée -> Buffer Overflow si strlen(raw_input) >= 64 */
    strcpy(local_buf, raw_input);

    /* VULNÉRABILITÉ 2 : Contrôle de longueur tardif (après corruption de la pile) et absence de liste blanche stricte */
    if (strlen(local_buf) == 0 || strlen(local_buf) > MAX_LEN) {
        return 0;
    }
    strcpy(sanitized, local_buf);
    return 1;
}

void run_c_case(const char *id, const char *input) {
    char out_buf[MAX_LEN];
    memset(out_buf, 0, sizeof(out_buf));
    int ok = validate_input_c(input, out_buf);
    if (ok) {
        printf("%s | C: ACCEPTED (UNSAFE!) | Len=%zu | Val=%s\n", id, strlen(out_buf), out_buf);
    } else {
        printf("%s | C: REJECTED (after copy) | Len=%zu\n", id, strlen(input));
    }
}

int main(void) {
    char max_64[65]; memset(max_64, 'B', 64); max_64[64] = '\0';
    char over_65[66]; memset(over_65, 'B', 64); over_65[64] = 'C'; over_65[65] = '\0';
    char long_70[71]; memset(long_70, 'A', 70); long_70[70] = '\0';

    run_c_case("TC01 (Normal alphanum)",   "user_01");
    run_c_case("TC02 (Valid filename)",    "report-2026.txt");
    run_c_case("TC03 (Single char)",       "a");
    run_c_case("TC04 (Empty string)",      "");
    run_c_case("TC05 (Exact max len 64)",  max_64);
    run_c_case("TC08 (Command inj ;)",      "file.txt; cat /etc/passwd");
    run_c_case("TC09 (Pipe inj |)",         "input | sh");
    run_c_case("TC10 (Subshell inj $())",   "$(whoami)");
    run_c_case("TC11 (Format string %n)",   "%x%x%x%n");
    run_c_case("TC12 (Path traversal /)",   "../../etc/shadow");
    run_c_case("TC06 (Max len + 1 = 65)",  over_65);
    run_c_case("TC07 (Buffer overflow 70)", long_70);
    return 0;
}