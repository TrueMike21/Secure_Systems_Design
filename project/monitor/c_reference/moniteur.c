#include "moniteur.h"
#include <string.h>

#define PAR_SECONDE 10
#define SECONDE     1000

struct moniteur {
    int            pret;
    unsigned char  droits[NB_ROLES][NB_COMMANDES];
    entree_audit_t audit[AUDIT_CAPACITE];
    int            tete, taille;
    int64_t        total, perdues, extraites;
    int64_t        echeances[NB_CLIENTS][PAR_SECONDE];
};

static struct moniteur instances[NB_INSTANCES];

static const char *const NOMS[NB_COMMANDES] = { "read", "status", "restart", "config" };

/* Options permises par commande, sans le tiret */
static const char *const OPTIONS[NB_COMMANDES] = { "v", "v", "nf", "n" };

static const unsigned char DROITS_INITIAUX[NB_ROLES][NB_COMMANDES] = {
    { 1, 1, 0, 0 }, { 1, 1, 1, 0 }, { 1, 1, 1, 1 }
};

moniteur_t *moniteur_instance(int i)
{
    return (i >= 0 && i < NB_INSTANCES) ? &instances[i] : NULL;
}

void moniteur_initialiser(moniteur_t *m)
{
    memset(m, 0, sizeof *m);
    memcpy(m->droits, DROITS_INITIAUX, sizeof m->droits);
    m->pret = 1;
}

/* Meme politique que politique.ads (P1 a P6) */
int reseau_autorise(const paquet_t *p)
{
    int src_ext = (p->source & 0xFFFFFF00u) == 0x0A090000u;
    int src_int = (p->source & 0xFFFFFF00u) == 0xC0A83C00u;
    int dst_ext = (p->destination & 0xFFFFFF00u) == 0x0A090000u;
    int dst_int = (p->destination & 0xFFFFFF00u) == 0xC0A83C00u;

    if (p->entree == EXTERNE ? !(src_ext && dst_int) : !(src_int && dst_ext))
        return 0;
    if (p->etat == ETABLI || p->etat == LIE)
        return 1;
    if (p->etat != NOUVEAU)
        return 0;
    if (p->entree == EXTERNE)
        return p->destination == 0xC0A83C05u && p->proto == P_TCP && p->port_dest == 23;
    return p->proto == P_ICMP_ECHO || (p->proto == P_TCP && p->port_dest == 23);
}

static int entree_valide(const char *s, size_t n)
{
    if (n < 1 || n > LONGUEUR_MAX)
        return 0;
    for (size_t i = 0; i < n; i++) {
        char c = s[i];
        if (!((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')
              || c == '_' || c == '-' || c == '.' || c == ' '))
            return 0;
    }
    return 1;
}

static motif_t evaluer(const moniteur_t *m, role_t qui, const paquet_t *o,
                       const char *s, size_t n, int *commande)
{
    if (!entree_valide(s, n))
        return REFUS_ENTREE_INVALIDE;
    if (!reseau_autorise(o))
        return REFUS_RESEAU;

    for (int c = 0; c < NB_COMMANDES; c++) {
        size_t k = strlen(NOMS[c]);
        if (n < k || memcmp(s, NOMS[c], k) != 0 || (n > k && s[k] != ' '))
            continue;
        *commande = c;
        if (n != k && !(n == k + 3 && s[k + 1] == '-'
                        && strchr(OPTIONS[c], s[k + 2]) != NULL))
            return REFUS_OPTION;
        return m->droits[qui][c] ? AUTORISEE : REFUS_ROLE;
    }
    return REFUS_COMMANDE;
}

static void journaliser(moniteur_t *m, entree_audit_t e)
{
    e.numero = ++m->total;
    if (m->taille < AUDIT_CAPACITE) {
        m->audit[(m->tete + m->taille++) % AUDIT_CAPACITE] = e;
    } else {
        m->audit[m->tete] = e;
        m->tete = (m->tete + 1) % AUDIT_CAPACITE;
        m->perdues++;
    }
}

motif_t moniteur_traiter(moniteur_t *m, int64_t moment, int client, role_t qui,
                         const paquet_t *origine, const char *req, size_t n)
{
    if (!m || !m->pret || !origine || (!req && n > 0) || moment < 0 || moment > TEMPS_MAX
        || client < 1 || client > NB_CLIENTS || (int)qui < 0 || qui >= NB_ROLES)
        return ERREUR_APPEL;

    int64_t *f = m->echeances[client - 1];
    int      commande = -1;
    motif_t  r;

    if (f[PAR_SECONDE - 1] > moment + SECONDE) {
        r = REFUS_HORLOGE;
    } else if (f[0] > moment) {
        r = REFUS_DEBIT;
    } else {
        memmove(f, f + 1, (PAR_SECONDE - 1) * sizeof *f);
        f[PAR_SECONDE - 1] = moment + SECONDE;
        r = evaluer(m, qui, origine, req, n, &commande);
    }
    journaliser(m, (entree_audit_t){ 0, moment, client, qui, commande, r });
    return r;
}

int moniteur_restreindre(moniteur_t *m, role_t qui, commande_t c)
{
    if (!m || !m->pret || (int)qui < 0 || qui >= NB_ROLES || (int)c < 0 || c >= NB_COMMANDES)
        return 0;
    m->droits[qui][c] = 0;
    return 1;
}

int moniteur_extraire(moniteur_t *m, entree_audit_t *e)
{
    if (!m || !m->pret || !e || m->taille == 0)
        return 0;
    *e = m->audit[m->tete];
    m->tete = (m->tete + 1) % AUDIT_CAPACITE;
    m->taille--;
    m->extraites++;
    return 1;
}

compteurs_t moniteur_compteurs(const moniteur_t *m)
{
    return (compteurs_t){ m->taille, m->total, m->perdues, m->extraites };
}

const char *motif_nom(motif_t r)
{
    static const char *const N[] = {
        "AUTORISEE", "REFUS_HORLOGE", "REFUS_DEBIT", "REFUS_ENTREE_INVALIDE",
        "REFUS_RESEAU", "REFUS_COMMANDE", "REFUS_OPTION", "REFUS_ROLE", "ERREUR"
    };
    return (unsigned)r < sizeof N / sizeof *N ? N[r] : "ERREUR";
}
