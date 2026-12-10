/* Meme protocole que tests/moniteur_cli.adb, pour la comparaison C / SPARK. */
#include "moniteur.h"
#include <inttypes.h>
#include <stdio.h>
#include <string.h>

static char ligne[8192], hexa[8192], req[4096];

static int indice(const char *s, const char *const *t, int n)
{
    for (int i = 0; i < n; i++)
        if (strcmp(s, t[i]) == 0) return i;
    return -1;
}

static int decoder(const char *h, size_t *n)
{
    *n = 0;
    if (strcmp(h, "-") == 0) return 1;
    size_t k = strlen(h);
    if (k % 2 != 0 || strspn(h, "0123456789abcdefABCDEF") != k) return 0;
    for (size_t i = 0; i < k / 2; i++) {
        unsigned v;
        sscanf(h + 2 * i, "%2x", &v);
        req[i] = (char)v;
    }
    *n = k / 2;
    return 1;
}

int main(void)
{
    static const char *const ROLES[] = { "LECTEUR", "OPERATEUR", "ADMINISTRATEUR" };
    static const char *const CMDS[]  = { "LIRE", "ETAT", "REDEMARRER", "CONFIGURER" };
    static const char *const ORIG[]  = { "ok", "port80", "usurpe", "invalide" };
    static const paquet_t PAQUETS[] = {
        { EXTERNE, 0x0A090005u, 0xC0A83C05u, P_TCP, 23, NOUVEAU },
        { EXTERNE, 0x0A090005u, 0xC0A83C05u, P_TCP, 80, NOUVEAU },
        { EXTERNE, 0xC0A83C05u, 0xC0A83C05u, P_TCP, 23, NOUVEAU },
        { EXTERNE, 0x0A090005u, 0xC0A83C05u, P_TCP, 23, INVALIDE }
    };
    for (int i = 0; i < NB_INSTANCES; i++) moniteur_initialiser(moniteur_instance(i));

    while (fgets(ligne, sizeof ligne, stdin)) {
        char a, s1[32], s2[32];
        int inst, client;
        int64_t t;
        size_t n;
        moniteur_t *m;
        if (sscanf(ligne, "%c %d", &a, &inst) != 2 || !(m = moniteur_instance(inst - 1))) {
            puts("ERREUR");
        } else if (a == 'R') {
            int q, o;
            if (sscanf(ligne, "R %*d %" SCNd64 " %d %31s %31s %8191s", &t, &client, s1, s2, hexa) != 5
                || (q = indice(s1, ROLES, 3)) < 0 || (o = indice(s2, ORIG, 4)) < 0
                || !decoder(hexa, &n))
                puts("ERREUR");
            else
                puts(motif_nom(moniteur_traiter(m, t, client, (role_t)q, &PAQUETS[o], req, n)));
        } else if (a == 'D') {
            int q, c;
            if (sscanf(ligne, "D %*d %31s %31s", s1, s2) != 2 || (q = indice(s1, ROLES, 3)) < 0
                || (c = indice(s2, CMDS, 4)) < 0)
                puts("ERREUR");
            else
                puts(moniteur_restreindre(m, (role_t)q, (commande_t)c) ? "OK" : "ERREUR");
        } else if (a == 'X') {
            entree_audit_t e;
            if (!moniteur_extraire(m, &e)) puts("VIDE");
            else printf("%" PRId64 " %" PRId64 " %d %s %s\n", e.numero, e.moment, e.client,
                        ROLES[e.qui], motif_nom(e.resultat));
        } else if (a == 'S') {
            compteurs_t c = moniteur_compteurs(m);
            printf("%d %" PRId64 " %" PRId64 " %" PRId64 "\n", c.taille, c.total, c.perdues, c.extraites);
        } else {
            puts("ERREUR");
        }
        fflush(stdout);
    }
    return 0;
}
