/* Version C equivalente au moniteur SPARK (M6).
   Type opaque : l'etat n'est visible que dans moniteur.c. Contrairement a la
   version SPARK, rien ici n'est prouve : les controles sont faits a l'execution. */
#ifndef MONITEUR_H
#define MONITEUR_H
#include <stddef.h>
#include <stdint.h>

#define AUDIT_CAPACITE 256
#define LONGUEUR_MAX   256
#define NB_CLIENTS     16
#define NB_INSTANCES   2
#define TEMPS_MAX      (((int64_t)1 << 62) - 1000)

typedef enum { LECTEUR, OPERATEUR, ADMINISTRATEUR, NB_ROLES } role_t;
typedef enum { LIRE, ETAT, REDEMARRER, CONFIGURER, NB_COMMANDES } commande_t;

typedef enum {
    AUTORISEE, REFUS_HORLOGE, REFUS_DEBIT, REFUS_ENTREE_INVALIDE,
    REFUS_RESEAU, REFUS_COMMANDE, REFUS_OPTION, REFUS_ROLE,
    ERREUR_APPEL   /* parametre hors domaine : impossible en Ada (types) */
} motif_t;

typedef enum { EXTERNE, INTERNE } entree_t;
typedef enum { P_TCP, P_UDP, P_ICMP_ECHO, P_AUTRE } proto_t;
typedef enum { NOUVEAU, ETABLI, LIE, INVALIDE } etat_t;

typedef struct {
    entree_t entree;
    uint32_t source, destination;
    proto_t  proto;
    uint16_t port_dest;
    etat_t   etat;
} paquet_t;

typedef struct {
    int64_t numero, moment;
    int     client;
    role_t  qui;
    int     commande;          /* -1 : inconnue */
    motif_t resultat;
} entree_audit_t;

typedef struct { int taille; int64_t total, perdues, extraites; } compteurs_t;

typedef struct moniteur moniteur_t;

/* Instances statiques (aucun malloc) ; NULL si i est hors de 0..1 */
moniteur_t *moniteur_instance(int i);
void        moniteur_initialiser(moniteur_t *m);
int         reseau_autorise(const paquet_t *p);
motif_t     moniteur_traiter(moniteur_t *m, int64_t moment, int client, role_t qui,
                             const paquet_t *origine, const char *req, size_t n);
int         moniteur_restreindre(moniteur_t *m, role_t qui, commande_t c);
int         moniteur_extraire(moniteur_t *m, entree_audit_t *e);
compteurs_t moniteur_compteurs(const moniteur_t *m);
const char *motif_nom(motif_t r);
#endif
