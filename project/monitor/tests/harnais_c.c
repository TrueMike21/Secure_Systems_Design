/* Harnais C (M7) : corpus dangereux, audit et debit sur moniteur.c */
#include "moniteur.h"
#include <stdio.h>
#include <string.h>

static int essais, echecs;

static void verifier(const char *nom, int ok)
{
    essais++;
    echecs += !ok;
    printf("%s %s\n", ok ? "OK   " : "ECHEC", nom);
}

#define S(x) x, sizeof(x) - 1

static const struct { const char *s; size_t n; motif_t attendu; } CAS[] = {
    { S("read; cat /etc/passwd"), REFUS_ENTREE_INVALIDE }, { S("read | sh"), REFUS_ENTREE_INVALIDE },
    { S("read && restart"), REFUS_ENTREE_INVALIDE },       { S("read || restart"), REFUS_ENTREE_INVALIDE },
    { S("read $(id)"), REFUS_ENTREE_INVALIDE },            { S("read `id`"), REFUS_ENTREE_INVALIDE },
    { S("read > /tmp/x"), REFUS_ENTREE_INVALIDE },         { S("read < /etc/shadow"), REFUS_ENTREE_INVALIDE },
    { S("read $HOME"), REFUS_ENTREE_INVALIDE },            { S("read &"), REFUS_ENTREE_INVALIDE },
    { S("read\nrestart"), REFUS_ENTREE_INVALIDE },         { S("read\r\nrestart"), REFUS_ENTREE_INVALIDE },
    { S("read\trestart"), REFUS_ENTREE_INVALIDE },         { S("%x%x%x%x"), REFUS_ENTREE_INVALIDE },
    { S("%n%n%n"), REFUS_ENTREE_INVALIDE },                { S("../../etc/passwd"), REFUS_ENTREE_INVALIDE },
    { S("read ..\\..\\windows"), REFUS_ENTREE_INVALIDE },  { S("' OR '1'='1"), REFUS_ENTREE_INVALIDE },
    { S("read\" -v"), REFUS_ENTREE_INVALIDE },             { S("<script>x</script>"), REFUS_ENTREE_INVALIDE },
    { S("read\0 -v"), REFUS_ENTREE_INVALIDE },             { S("\0"), REFUS_ENTREE_INVALIDE },
    { S("\xff\xfe\xfd"), REFUS_ENTREE_INVALIDE },          { S("read\x7f"), REFUS_ENTREE_INVALIDE },
    { S("read\x1b[2J"), REFUS_ENTREE_INVALIDE },           { S(""), REFUS_ENTREE_INVALIDE },
    { S("read*"), REFUS_ENTREE_INVALIDE },                 { S("read ~"), REFUS_ENTREE_INVALIDE },
    { S(" read"), REFUS_COMMANDE },                        { S("READ"), REFUS_COMMANDE },
    { S("readx"), REFUS_COMMANDE },                        { S("rm -rf"), REFUS_COMMANDE },
    { S("read  -v"), REFUS_OPTION },                       { S("read -v -v"), REFUS_OPTION },
    { S("read -f"), REFUS_OPTION },                        { S("restart --force"), REFUS_OPTION }
};

int main(void)
{
    const int n = (int)(sizeof CAS / sizeof *CAS);
    const paquet_t ok = { EXTERNE, 0x0A090005u, 0xC0A83C05u, P_TCP, 23, NOUVEAU };
    moniteur_t *a = moniteur_instance(0), *b = moniteur_instance(1);
    char nom[64], longue[257];
    entree_audit_t e;
    compteurs_t c;
    int admises = 0;

    verifier("appel avant initialisation refuse",
             moniteur_traiter(a, 0, 1, LECTEUR, &ok, "read", 4) == ERREUR_APPEL);
    moniteur_initialiser(a);
    moniteur_initialiser(b);

    for (int i = 0; i < n; i++) {
        motif_t r = moniteur_traiter(a, 1000 * (i + 1), 1, ADMINISTRATEUR, &ok, CAS[i].s, CAS[i].n);
        int lue = moniteur_extraire(a, &e);
        snprintf(nom, sizeof nom, "X%02d %s, audite", i + 1, motif_nom(r));
        verifier(nom, r == CAS[i].attendu && lue && e.resultat == r && e.numero == i + 1);
    }
    memset(longue, 'a', sizeof longue);
    verifier("256 octets", moniteur_traiter(a, 900000, 1, LECTEUR, &ok, longue, 256) == REFUS_COMMANDE);
    verifier("257 octets", moniteur_traiter(a, 901000, 1, LECTEUR, &ok, longue, 257) == REFUS_ENTREE_INVALIDE);
    verifier("client 0", moniteur_traiter(a, 902000, 0, LECTEUR, &ok, "read", 4) == ERREUR_APPEL);
    verifier("client 17", moniteur_traiter(a, 902000, 17, LECTEUR, &ok, "read", 4) == ERREUR_APPEL);

    verifier("instance b intacte", moniteur_compteurs(b).total == 0);
    for (int i = 0; i < 1000; i++)
        admises += moniteur_traiter(b, 5000 + i, 2, LECTEUR, &ok, "read", 4) == AUTORISEE;
    c = moniteur_compteurs(b);
    verifier("debit : 10 admises sur 1000", admises == 10);
    verifier("audit : 256 presentes, 744 perdues comptees",
             c.taille == 256 && c.total == 1000 && c.perdues == 744);
    verifier("audit : la plus ancienne est la 745e", moniteur_extraire(b, &e) && e.numero == 745);

    printf("Essais : %d  Echecs : %d\n", essais, echecs);
    return echecs > 0;
}
