#!/usr/bin/env python3
#         VERIFIE_RESSOURCES.PY  CONTROLE DES FICHIERS DE RESSOURCES D'UNE IMAGE DE VOLUME KALINDA (LOT 6J), HORS SYSTEME
#
#         LIT L'IMAGE SANS PASSER PAR KALINDA (LE CATALOGUE ET LES EXTENSIONS PAR scripts/verifie_volume.py) ET VERIFIE
#         CHAQUE FICHIER DE RESSOURCES, C'EST-A-DIRE CHAQUE FICHIER DONT LE NOM COMMENCE PAR "#" :
#           - L'EN-TETE (OCTET 0 : LA PREMIERE DONNEE ANNONCEE A L'OCTET 257) ET LE POINTEUR DE CARTE (OCTET 257 : "RMAP",
#             L'OCTET DE LA CARTE, SON NOMBRE D'ELEMENTS) ; UN FICHIER SANS POINTEUR EST UN FICHIER VIDE D'AVANT LE LOT 6J
#             (LE #Desktop DU VOLUME FA.xz) : IL N'EST PAS LU PLUS LOIN ;
#           - LA CARTE : SES BORNES, LES TYPES PUIS LES REFERENCES, LES REFERENCES DE CHAQUE TYPE CONTIGUES ET DANS L'ORDRE
#             DES TYPES, AUCUN TYPE EN DOUBLE NI SANS REFERENCE ;
#           - LES DONNEES : CHACUNE (SA TAILLE PUIS SES OCTETS) ENTRE L'OCTET 269 ET LA CARTE, SANS RECOUVREMENT ;
#           - LE BLOC DES NOMS, QUI SUIT LA CARTE : DES CHAINES DE STYLE PASCAL (UN OCTET DE LONGUEUR, PUIS LES CARACTERES)
#             QUI LE REMPLISSENT EXACTEMENT, AUCUNE VIDE NI FINIE PAR UN BLANC, CHACUNE DESIGNEE PAR UNE REFERENCE ET UNE
#             SEULE ; UNE REFERENCE SANS NOM PORTE LE DECALAGE -1 ;
#           - CE QUE LE LOT 6J GARANTIT APRES UPDATE_RES_FILE : PAS DE TROU (LES DONNEES SE SUIVENT DEPUIS L'OCTET 269, LA
#             CARTE LES SUIT, PUIS LES NOMS, QUI FINISSENT LE FICHIER), UNE CARTE SANS ADRESSE (POIGNEES, CHAINAGE, BLOC DES
#             NOMS), SANS FICHIER, SANS INDICATEUR DE MODIFICATION. CE SONT DES REMARQUES, ET DES DEFAUTS AVEC -s.
#         AVEC -a FICHIER, LES LIGNES "FICHIER NOM" ET "ATTENDU NOM TYPE ID TAILLE SOMME NOMHEXA" DU BANC essai_ressources
#         DISENT CE QUE CHAQUE FICHIER DOIT CONTENIR : SEULS CES FICHIERS SONT VERIFIES, ET LEURS RESSOURCES SONT COMPAREES
#         (TYPE, ID, TAILLE, SOMME DU CONTENU, NOM EN HEXADECIMAL OU "-"). UNE LIGNE "LACHE NOM" DIT QUE LA DERNIERE MISE A
#         JOUR DU FICHIER A ECHOUE (VOLUME PLEIN) : IL DOIT ETRE LISIBLE, MAIS PEUT GARDER DES TROUS.
#
#         LA DISPOSITION DE LA CARTE EST CELLE QUE GNAT 13 DONNE AUX TYPES DE RESOURCES (kalinda.ads) SUR x86_64
#         (gcc -c -gnatR2) : 56 OCTETS D'EN-TETE, 32 OCTETS PAR ELEMENT. ELLE EST A REVOIR SI CES TYPES CHANGENT.
#
#         USAGE       scripts/verifie_ressources.py IMAGE [-v] [-l] [-s] [-a FICHIER]
#                       -v  UNE LIGNE PAR FICHIER      -l  LISTE LES RESSOURCES      -s  STRICT (FICHIERS DU LOT 6J)
#         CODE        0 SI TOUT EST COHERENT, 1 SINON, 2 SI L'IMAGE N'EST PAS UN VOLUME COHERENT

import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True                            # PAS DE __pycache__ DANS LE DEPOT
import verifie_volume

RMAP = 0x524D4150
PREMIERE_DONNEE = 269
ENTETE, ELEMENT = 56, 32
RES_TYP, RES_REF = 0, 1
ATTRIBUTS = ("modifiee", "prechargee", "protegee", "verrouillee", "purgeable", "zone systeme")

defauts = []
remarques = []


def u8(d, o):
    return d[o]


def s16(d, o):
    return struct.unpack_from("<h", d, o)[0]


def s32(d, o):
    return struct.unpack_from("<i", d, o)[0]


def u64(d, o):
    return struct.unpack_from("<Q", d, o)[0]


def somme(octets):                                        # COMME LE BANC
    s = 0
    for b in octets:
        s = (s * 31 + b) % 1000003
    return s


def fichier(nom, d, strict, liste):
    """REND LA LISTE DES RESSOURCES ( TYPE, ID, TAILLE, SOMME, NOM EN HEXADECIMAL OU "-" ), OU None SI LE FICHIER N'EST
    PAS LISIBLE"""
    def defaut(texte):
        defauts.append("%s : %s" % (nom, texte))

    def reserve(texte):
        (defauts if strict else remarques).append("%s : %s" % (nom, texte))

    if len(d) < 257 + 4:
        defaut("%d octets : trop court pour un fichier de ressources" % len(d))
        return None
    if s32(d, 0) != 257:
        defaut("en-tete : premiere donnee annoncee a l'octet %d, attendu 257" % s32(d, 0))
        return None
    if s32(d, 257) != RMAP:
        remarques.append("%s : pas de pointeur de carte, un fichier vide d'avant le lot 6j" % nom)
        return []
    if len(d) < PREMIERE_DONNEE + ENTETE:
        defaut("%d octets : trop court pour une carte" % len(d))
        return None
    carte, n = s32(d, 261), s32(d, 265)
    if carte < PREMIERE_DONNEE:
        defaut("pointeur de carte a l'octet %d, avant les donnees" % carte)
        return None
    if n < 0 or n > 32767 or carte + ENTETE + ELEMENT * n > len(d):
        defaut("carte de %d element(s) a l'octet %d : hors du fichier (%d octets)" % (n, carte, len(d)))
        return None
    premier, dernier = s16(d, carte), s16(d, carte + 2)
    if (premier, dernier) != ((1, n) if n else (2, 1)):
        defaut("carte : bornes %d .. %d pour %d element(s)" % (premier, dernier, n))
        return None
    noms = carte + ENTETE + ELEMENT * n                    # LE BLOC DES NOMS SUIT LA CARTE
    tn = s32(d, carte + 40)
    if tn < 0 or noms + tn > len(d):
        defaut("bloc des noms de %d octet(s) a l'octet %d : hors du fichier (%d octets)" % (tn, noms, len(d)))
        return None
    if noms + tn != len(d):
        reserve("%d octet(s) apres les noms" % (len(d) - noms - tn))
    if (s32(d, carte + 8), s32(d, carte + 12), s16(d, carte + 16), s32(d, carte + 20)) != (257, carte, n, tn):
        reserve("carte : copie d'en-tete (%d, %d, %d, %d), attendu (257, %d, %d, %d)"
                % (s32(d, carte + 8), s32(d, carte + 12), s16(d, carte + 16), s32(d, carte + 20), carte, n, tn))
    if n and u8(d, carte + 24) != 0:
        reserve("carte : un fichier ouvert y est note (volume %d)" % u8(d, carte + 24))
    attrs = u8(d, carte + 28)
    if attrs & 1:
        reserve("carte : indicateur MAP_CHANGED ecrit")
    if attrs & 4:
        defaut("carte : MAP_READ_ONLY ecrit")
    if attrs & 8:
        defaut("carte : ROM_FILE ecrit")
    if u64(d, carte + 32) != 0:
        reserve("carte : poignee du bloc des noms non nulle (%#x)" % u64(d, carte + 32))
    if n and u64(d, carte + 48) != 0:
        reserve("carte : chainage non nul (%#x)" % u64(d, carte + 48))
    chaines = {}                                          # DECALAGE -> LE NOM ; LES CHAINES REMPLISSENT LE BLOC
    k = 0
    while k < tn:
        lg = u8(d, noms + k)
        if lg == 0 or k + lg >= tn:
            defaut("noms : chaine de %d caractere(s) au decalage %d d'un bloc de %d octet(s)" % (lg, k, tn))
            return None
        chaines[k] = d[noms + k + 1:noms + k + 1 + lg]
        if chaines[k].endswith(b" "):
            defaut("noms : le nom au decalage %d finit par un blanc" % k)
        k += lg + 1
    if n == 0:
        if tn:
            defaut("noms : %d octet(s) pour une carte vide" % tn)
        return []
    nt = s16(d, carte + 30) - 1
    if nt < 1 or nt >= n:
        defaut("carte : %d type(s) pour %d element(s)" % (nt, n))
        return None
    types = []
    suivante = nt + 1
    for i in range(1, nt + 1):
        e = carte + ENTETE + ELEMENT * (i - 1)
        t, a, b = d[e + 8:e + 12], s16(d, e + 12), s16(d, e + 14)
        if u8(d, e) != RES_TYP:
            defaut("carte : l'element %d n'est pas un type" % i)
            return None
        if t in [x[0] for x in types]:
            defaut("carte : type %r en double" % t.decode("latin-1"))
        if a != suivante or b < a or b > n:
            defaut("carte : type %r, references %d .. %d, attendues a partir de %d" % (t.decode("latin-1"), a, b, suivante))
            return None
        types.append((t, a, b))
        suivante = b + 1
    if suivante != n + 1:
        defaut("carte : les types couvrent les references jusqu'a %d, il y en a jusqu'a %d" % (suivante - 1, n))
        return None
    ressources = []
    places = []
    designes = {}                                         # DECALAGE D'UN NOM -> LES REFERENCES QUI LE DESIGNENT
    for t, a, b in types:
        for r in range(a, b + 1):
            e = carte + ENTETE + ELEMENT * (r - 1)
            qui = "%s %d" % (t.decode("latin-1"), s16(d, e + 8))
            if u8(d, e) != RES_REF:
                defaut("carte : l'element %d n'est pas une reference" % r)
                return None
            ofs = s32(d, e + 20) & 0xFFFFFF
            on = s32(d, e + 12)
            nom = "-"
            if on != -1:
                if on not in chaines:
                    defaut("%s : decalage de nom %d, qui n'est pas le debut d'une chaine du bloc" % (qui, on))
                else:
                    nom = chaines[on].hex().upper()
                    designes.setdefault(on, []).append(qui)
            if u8(d, e + 16) & 1:
                reserve("%s : indicateur RES_CHANGED ecrit" % qui)
            if u64(d, e + 24) != 0:
                reserve("%s : poignee non nulle (%#x)" % (qui, u64(d, e + 24)))
            if ofs < PREMIERE_DONNEE or ofs + 4 > carte:
                defaut("%s : donnee a l'octet %d, hors de 269 .. %d" % (qui, ofs, carte))
                continue
            taille = s32(d, ofs)
            if taille < 0 or ofs + 4 + taille > carte:
                defaut("%s : donnee de %d octets a l'octet %d, qui deborde sur la carte (octet %d)" % (qui, taille, ofs, carte))
                continue
            places.append((ofs, ofs + 4 + taille, qui))
            contenu = d[ofs + 4:ofs + 4 + taille]
            ressources.append((t.decode("latin-1"), s16(d, e + 8), taille, somme(contenu), nom))
            if liste:
                lesquels = [x for k, x in enumerate(ATTRIBUTS) if u8(d, e + 16) >> k & 1]
                texte = "" if on not in chaines else '  "%s"' % chaines[on].decode("latin-1")
                print("    %s  %5d octets a l'octet %6d  %s%s" % (qui.ljust(12), taille, ofs, ", ".join(lesquels), texte))
    for k in sorted(chaines):
        if len(designes.get(k, [])) != 1:
            defaut("noms : le nom au decalage %d est designe par %d reference(s) %s"
                   % (k, len(designes.get(k, [])), designes.get(k, [])[:3]))
    places.sort()
    fin = PREMIERE_DONNEE
    for a, b, qui in places:
        if a < fin:
            defaut("%s : sa donnee (octets %d .. %d) en recouvre une autre" % (qui, a, b - 1))
        elif a > fin:
            reserve("trou de %d octet(s) avant la donnee de %s (octet %d)" % (a - fin, qui, a))
        fin = max(fin, b)
    if fin != carte:
        reserve("trou de %d octet(s) entre les donnees et la carte" % (carte - fin))
    return ressources


def verifie(chemin, bavard, liste, strict, attendu):
    recolte = {}
    code = verifie_volume.verifie(chemin, recolte=recolte)
    if code == 2:
        return 2
    if code:
        remarques.append("le volume lui-meme a des defauts (voir verifie_volume.py)")
    voulus = None
    laches = set()                                        # FICHIERS DONT LA DERNIERE MISE A JOUR A ECHOUE : DES TROUS SONT PERMIS
    if attendu is not None:
        voulus = {}
        for ligne in open(attendu, encoding="latin-1"):
            mots = ligne.split()
            if ligne.startswith("FICHIER ") and len(mots) == 2:
                voulus.setdefault(mots[1], [])
            elif ligne.startswith("LACHE ") and len(mots) == 2:
                laches.add(mots[1])
            elif ligne.startswith("ATTENDU ") and len(mots) >= 7:
                voulus.setdefault(mots[1], []).append((ligne[11:15], int(mots[-4]), int(mots[-3]), int(mots[-2]), mots[-1]))
    vus = 0
    for (dossier, nom, partie), d in sorted(recolte.items()):
        if not nom.startswith("#") or partie != 0:
            continue
        if voulus is not None and (dossier != 1 or nom[1:] not in voulus):
            continue
        vus += 1
        if liste:
            print("  %d:%s" % (dossier, nom))
        r = fichier("%d:%s" % (dossier, nom), d, strict and nom[1:] not in laches, liste)
        if bavard and r is not None:
            print("  %d:%-20s %6d octets, %3d ressource(s), %5d octets de donnees"
                  % (dossier, nom, len(d), len(r), sum(x[2] for x in r)))
        if voulus is not None and r is not None:
            v = voulus.pop(nom[1:])
            if sorted(v) != sorted(r):
                manque = [x for x in v if x not in r]
                trop = [x for x in r if x not in v]
                defauts.append("%d:%s : %d ressource(s), %d attendue(s) ; absentes ou differentes %s ; en trop %s"
                               % (dossier, nom, len(r), len(v), manque[:4], trop[:4]))
        elif voulus is not None:
            voulus.pop(nom[1:])
    if voulus:
        for n in voulus:
            defauts.append("le fichier #%s attendu n'est pas a la racine du volume" % n)
    for r in remarques:
        print("REMARQUE  " + r)
    for e in defauts:
        print("DEFAUT    " + e)
    if defauts:
        print("%s : %d DEFAUT(S) DANS LES FICHIERS DE RESSOURCES" % (chemin, len(defauts)))
        return 1
    print("%s : %d FICHIER(S) DE RESSOURCES COHERENT(S)" % (chemin, vus))
    return 0


if __name__ == "__main__":
    a = sys.argv[1:]
    attendu = None
    if "-a" in a:
        k = a.index("-a")
        attendu = a[k + 1]
        del a[k:k + 2]
    arguments = [x for x in a if not x.startswith("-")]
    options = "".join(x for x in a if x.startswith("-"))
    if len(arguments) != 1:
        print("USAGE : verifie_ressources.py IMAGE [-v] [-l] [-s] [-a FICHIER]")
        sys.exit(2)
    sys.exit(verifie(arguments[0], "v" in options, "l" in options, "s" in options or attendu is not None, attendu))
