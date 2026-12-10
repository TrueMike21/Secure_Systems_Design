#!/usr/bin/env python3
"""Harnais M7 : rejoue le corpus, sature l'audit et le debit, compare C et SPARK.

Usage : python harnais.py PROGRAMME [AUTRE_PROGRAMME]
Chaque programme suit le protocole decrit dans moniteur_cli.adb.
"""
import ast
import os
import random
import subprocess
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
echecs = essais = 0


def verifier(nom, obtenu, attendu):
    global echecs, essais
    essais += 1
    ok = obtenu == attendu
    echecs += not ok
    print(("OK    " if ok else "ECHEC ") + nom + " | " + str(obtenu)
          + ("" if ok else "  attendu : " + str(attendu)))


def octets(texte):
    """Evalue b"..." , b"..." * n et leur somme, sans eval."""
    def calc(n):
        if isinstance(n, ast.BinOp) and isinstance(n.op, ast.Add):
            return calc(n.left) + calc(n.right)
        if isinstance(n, ast.BinOp) and isinstance(n.op, ast.Mult):
            return calc(n.left) * ast.literal_eval(n.right)
        return ast.literal_eval(n)
    return calc(ast.parse(texte.strip(), mode="eval").body)


def corpus():
    with open(os.path.join(ICI, "corpus_dangereux.txt"), encoding="ascii") as f:
        for ligne in f:
            if ligne.strip() and not ligne.startswith("#"):
                nom, motif, entree = ligne.split("|", 2)
                yield nom.strip(), motif.strip(), octets(entree)


def lancer(programme, lignes):
    r = subprocess.run([programme], input="\n".join(lignes) + "\n", text=True,
                       stdout=subprocess.PIPE, timeout=120, check=True)
    sorties = r.stdout.splitlines()
    if len(sorties) != len(lignes):
        raise SystemExit(f"{programme} : {len(sorties)} reponses pour {len(lignes)} lignes")
    return sorties


def req(t, client, role, origine, donnees, inst=1):
    return f"R {inst} {t} {client} {role} {origine} {donnees.hex() or '-'}"


def essais_fixes(prog):
    print(f"--- {prog}")
    cas = list(corpus())
    lignes = [req(1000 * (i + 1), 1, "ADMINISTRATEUR", "ok", d) for i, (_, _, d) in enumerate(cas)]
    s = lancer(prog, lignes + ["S 1"] + ["X 1"] * len(cas))
    n = len(cas)
    for (nom, motif, _), obtenu in zip(cas, s):
        verifier(nom, obtenu, motif)
    verifier("corpus : tout est audite", s[n], f"{n} {n} 0 0")
    verifier("corpus : motifs audites", [x.split()[4] for x in s[n + 1:]], [c[1] for c in cas])

    # Debit : 1000 requetes dans la meme seconde, puis un autre client
    s = lancer(prog, [req(5000 + i % 1000, 1, "LECTEUR", "ok", b"read") for i in range(1000)]
               + [req(5999, 2, "LECTEUR", "ok", b"read"), "S 1"])
    verifier("debit : admises sur 1000", s[:1000].count("AUTORISEE"), 10)
    verifier("debit : refusees sur 1000", s[:1000].count("REFUS_DEBIT"), 990)
    verifier("debit : autre client", s[1000], "AUTORISEE")
    verifier("debit : refus audites, pertes comptees", s[1001], "256 1001 745 0")

    # Audit : 10000 decisions, puis lecture complete
    s = lancer(prog, [req(1000 * i, 1, "LECTEUR", "ok", b"status") for i in range(10000)]
               + ["S 1"] + ["X 1"] * 257 + ["S 1"])
    verifier("audit : 10000 decisions", s[10000], "256 10000 9744 0")
    verifier("audit : numeros contigus", [int(x.split()[0]) for x in s[10001:10257]],
             list(range(9745, 10001)))
    verifier("audit : file vide", s[10257], "VIDE")
    verifier("audit : bilan", s[10258], "0 10000 9744 256")

    # Deux instances et raffinement
    s = lancer(prog, ["D 1 OPERATEUR REDEMARRER",
                      req(0, 1, "OPERATEUR", "ok", b"restart", 1),
                      req(0, 1, "OPERATEUR", "ok", b"restart", 2)])
    verifier("instances : 1 restreinte, 2 intacte", s, ["OK", "REFUS_ROLE", "AUTORISEE"])


def comparer(a, b, nombre=20000, graine=4799):
    """Memes lignes aleatoires aux deux versions : les reponses doivent etre egales."""
    alea = random.Random(graine)
    mots = [b"read", b"status", b"restart", b"config", b" ", b"-v", b"-n", b"-f", b"x", b";", b"\x00"]
    dangereux = [d for _, _, d in corpus()]
    lignes, t = [], 0
    for _ in range(nombre):
        t += alea.choice((0, 1, 20, 150))
        k = alea.random()
        if k < 0.02:
            lignes.append(f"X {alea.randint(1, 2)}")
        elif k < 0.03:
            lignes.append(f"S {alea.randint(1, 2)}")
        elif k < 0.0305:
            lignes.append("D 2 " + alea.choice(("LECTEUR LIRE", "OPERATEUR ETAT")))
        else:
            c = alea.choice((b"read", b"status", b"restart", b"config"))
            d = alea.choice((c, c + b" " + alea.choice((b"-v", b"-n", b"-f")),
                             b"".join(alea.choices(mots, k=alea.randint(1, 4))),
                             alea.choice(dangereux)))
            recul = 2000 if alea.random() < 0.01 else 0
            lignes.append(req(max(0, t - recul), alea.randint(1, 4),
                              alea.choice(("LECTEUR", "OPERATEUR", "ADMINISTRATEUR")),
                              alea.choice(("ok", "ok", "ok", "port80", "usurpe", "invalide")),
                              d, alea.randint(1, 2)))
    ra, rb = lancer(a, lignes), lancer(b, lignes)
    print("--- comparaison")
    ecarts = [(x, y, z) for x, y, z in zip(lignes, ra, rb) if y != z]
    for e in ecarts[:5]:
        print("ecart :", *e)
    motifs = sorted({x for l, x in zip(lignes, ra) if l[0] == "R"})
    print("motifs rencontres :", ", ".join(motifs))
    verifier(f"C = SPARK sur {nombre} lignes (graine {graine})", len(ecarts), 0)
    verifier("les 8 motifs sont couverts", len(motifs), 8)


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3):
        raise SystemExit(__doc__)
    for p in sys.argv[1:]:
        essais_fixes(os.path.abspath(p))
    if len(sys.argv) == 3:
        comparer(*map(os.path.abspath, sys.argv[1:]))
    print(f"Essais : {essais}  Echecs : {echecs}")
    sys.exit(echecs > 0)
