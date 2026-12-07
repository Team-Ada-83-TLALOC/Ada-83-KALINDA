#!/usr/bin/env python3
#         VERIFIE_VOLUME.PY  CONTROLE DE COHERENCE D'UNE IMAGE DE VOLUME KALINDA (LOT 6H), HORS SYSTEME
#
#         LIT L'IMAGE (LE FICHIER LINUX D'UNE DISQUETTE) SANS PASSER PAR FILES ET VERIFIE :
#           - L'ENREGISTREMENT DE VOLUME (BLOC 3) ET LA CARTE DES BLOCS D'ALLOCATION (BLOC 4) ;
#           - LES DEUX B-ARBRES (CATALOGUE, EXTENSIONS) : GENRE ET REMPLISSAGE DES NOEUDS, CLES STRICTEMENT CROISSANTES,
#             CLE DE TIGE EGALE OU INFERIEURE A LA PREMIERE CLE DU FILS ET SUPERIEURE AU FILS PRECEDENT, FEUILLES TOUTES A LA
#             MEME PROFONDEUR, CHAINAGE AVANT ET ARRIERE DES FEUILLES, NOEUDS LIBRES, COMPTE DES NOEUDS ;
#           - LE CATALOGUE : UN ENREGISTREMENT BUREAU PAR ELEMENT, SON LIEN REMONTANT (DOSSIER) OU SON ENREGISTREMENT
#             FICHIER, LES VALENCES, LES NOMBRES DE DOSSIERS ET DE FICHIERS, LES IDENTIFICATEURS, LES NOMS (LONGUEUR,
#             DEUX NOMS D'UN DOSSIER EGAUX A LA CASSE PRES) ;
#           - LES EXTENSIONS : CHAQUE PARTIE DE FICHIER A AUTANT DE BLOCS QUE SA FIN PHYSIQUE, FIN LOGIQUE <= FIN PHYSIQUE,
#             TRIPLETS DE L'ARBRE DES EXTENSIONS SANS TROU NI ORPHELIN, AUCUN BLOC DONNE DEUX FOIS ;
#           - LA CARTE : EXACTEMENT LES BLOCS DES FICHIERS ET DES ARBRES (NI BLOC PERDU, NI BLOC OCCUPE NON MARQUE), ET LE
#             COMPTE DES BLOCS LIBRES.
#
#         LA DISPOSITION DES ENREGISTREMENTS EST CELLE QUE GNAT 13 DONNE AUX TYPES DE kalinda-files-impl.adb SUR x86_64
#         (gcc -c -gnatR2) ; ELLE EST A REVOIR SI CES TYPES CHANGENT.
#
#         USAGE       scripts/verifie_volume.py IMAGE [-v] [-c] [-l]
#                       -v  DECRIT LE VOLUME (ARBRES, ELEMENTS)        -l  LISTE LE CATALOGUE
#                       -c  DEUX NOMS EGAUX A LA CASSE PRES SONT UNE ERREUR (UN VOLUME ANTERIEUR AU LOT 6H PEUT EN AVOIR :
#                           SANS -c, C'EST UNE REMARQUE)
#         CODE        0 SI LE VOLUME EST COHERENT, 1 SINON, 2 SI L'IMAGE N'EST PAS UN VOLUME

import struct
import sys

BLOC = 512
FREE, STEM, LEAF = 0, 1, 2
UP_LNK, DESK_REC, FILE_REC = 0, 1, 2
FILE_ELT, FOLDER_ELT = 0, 1
ID_EXTENSIONS, ID_CATALOGUE = 3, 4

erreurs = []
remarques = []


def erreur(texte):
    if len(erreurs) < 200:
        erreurs.append(texte)


def u16(d, o):
    return struct.unpack_from("<H", d, o)[0]


def s16(d, o):
    return struct.unpack_from("<h", d, o)[0]


def u32(d, o):
    return struct.unpack_from("<I", d, o)[0]


def s32(d, o):
    return struct.unpack_from("<i", d, o)[0]


def nom(d, o):
    n = d[o]
    return d[o + 1:o + 1 + min(n, 31)].decode("latin-1"), n


def triplet(d, o):
    return [(u16(d, o + 4 * i), u16(d, o + 4 * i + 2)) for i in range(3)]


def majuscule(c):                                         # COMME FILES.MAJUSCULE : LATIN-1, LETTRES ACCENTUEES COMPRISES
    k = ord(c)
    if 97 <= k <= 122 or (224 <= k <= 254 and k != 247):
        return chr(k - 32)
    return c


def sans_casse(s):
    return "".join(majuscule(c) for c in s)


class Arbre:
    def __init__(self, image, v, o, ident, libelle):
        self.image = image
        self.v = v
        self.ident = ident
        self.libelle = libelle
        self.alloc = u16(v, o)
        self.xtt = triplet(v, o + 4)
        self.racine = u32(v, o + 16)
        self.utilises = u32(v, o + 20)
        self.blocs = u32(v, o + 24)
        self.extensions = [x for x in self.xtt if x[1] > 0]   # COMPLETEES PAR L'ARBRE DES EXTENSIONS (VOIR complete)
        self.noeuds = {}

    def bloc_disque(self, n, premier):                    # NOEUD n (DE 1) -> BLOC LOGIQUE DU DISQUE (DE 1)
        reste = n
        for debut, taille in self.extensions:
            if reste <= taille:
                return debut + reste - 1 + premier - 1
            reste -= taille
        return None

    def lit(self, n, premier):
        if n in self.noeuds:
            return self.noeuds[n]
        b = self.bloc_disque(n, premier)
        if b is None or b * BLOC > len(self.image):
            return None
        d = self.image[(b - 1) * BLOC:b * BLOC]
        self.noeuds[n] = d
        return d


def entete(d):
    v = int.from_bytes(d[0:5], "little")
    return v & 3, (v >> 2) & 0x7FFFFFFF, d[5]             # GENRE, SUIVANT, NOMBRE D'ELEMENTS


class Forme:                                              # LA FORME DES NOEUDS D'UN ARBRE
    def __init__(self, cle, tige, feuille, donnee, max_tige, max_feuille, prec):
        self.cle, self.tige, self.feuille, self.donnee = cle, tige, feuille, donnee
        self.max_tige, self.max_feuille, self.prec = max_tige, max_feuille, prec


def cle_cat(d, o):
    genre = d[o + 4]
    proprio = s16(d, o)
    if genre == DESK_REC:
        n, longueur = nom(d, o + 5)
        return (proprio, genre, n.encode("latin-1"), longueur)
    if genre == FILE_REC:
        return (proprio, genre, s16(d, o + 2), 0)
    return (proprio, genre, 0, 0)


def ordre_cat(k):                                         # L'ORDRE DE "<=" SUR KTKEY : DOSSIER, GENRE, PUIS NOM OU FICHIER
    return (k[0], k[1], k[2])


def cle_xt(d, o):
    return (d[o] & 1, s16(d, o + 2), u16(d, o + 4))        # PARTIE (0 RESSOURCES, 1 DONNEES), FICHIER, PREMIER BLOC


FORME_CAT = Forme(cle_cat, 44, 98, 37, 11, 5, 496)
FORME_XT = Forme(cle_xt, 16, 20, 8, 31, 25, 506)


def parcours(a, f, premier, ordre):
    """VERIFIE L'ARBRE a ET REND SES FEUILLES [( CLE, DONNEES )] DANS L'ORDRE"""
    feuilles = []                                         # ( NOEUD, PREC, SUIVANT ) DANS L'ORDRE DU PARCOURS
    elements = []
    vus = set()
    profondeurs = set()

    def descend(n, niveau, borne):
        if n < 1 or n > a.utilises:
            erreur("%s : noeud %d hors de 1 .. %d" % (a.libelle, n, a.utilises))
            return
        if n in vus:
            erreur("%s : noeud %d atteint deux fois" % (a.libelle, n))
            return
        vus.add(n)
        d = a.lit(n, premier)
        if d is None:
            erreur("%s : noeud %d hors du fichier de l'arbre" % (a.libelle, n))
            return
        genre, suivant, nb = entete(d)
        if genre == FREE:
            erreur("%s : noeud libre %d dans l'arbre" % (a.libelle, n))
        elif genre == STEM:
            if nb > f.max_tige:
                erreur("%s : tige %d de %d elements (au plus %d)" % (a.libelle, n, nb, f.max_tige))
                nb = f.max_tige
            if nb == 0:
                erreur("%s : tige %d vide" % (a.libelle, n))
            precedente = None
            for i in range(nb):
                o = 6 + i * f.tige
                k = f.cle(d, o)
                fils = u32(d, o + f.tige - 4) if f is FORME_CAT else u32(d, o + 8)
                if precedente is not None and not ordre(precedente) < ordre(k):
                    erreur("%s : tige %d, cles %d et %d pas croissantes" % (a.libelle, n, i, i + 1))
                if i == 0 and borne is not None and ordre(k) < ordre(borne):
                    erreur("%s : tige %d, premiere cle inferieure a celle de la tige parente" % (a.libelle, n))
                precedente = k
                descend(fils, niveau + 1, k)
        elif genre == LEAF:
            profondeurs.add(niveau)
            if nb > f.max_feuille:
                erreur("%s : feuille %d de %d elements (au plus %d)" % (a.libelle, n, nb, f.max_feuille))
                nb = f.max_feuille
            if nb == 0 and n != a.racine:
                erreur("%s : feuille %d vide" % (a.libelle, n))
            prec = u32(d, f.prec) & 0x7FFFFFFF
            feuilles.append((n, prec, suivant))
            for i in range(nb):
                o = 6 + i * f.feuille
                k = f.cle(d, o)
                if i == 0 and borne is not None and ordre(k) < ordre(borne):
                    erreur("%s : feuille %d, premiere cle inferieure a la cle de sa tige" % (a.libelle, n))
                elements.append((k, d[o + f.donnee:o + f.feuille], n))
        else:
            erreur("%s : noeud %d de genre inconnu" % (a.libelle, n))

    descend(a.racine, 0, None)
    if len(profondeurs) > 1:
        erreur("%s : feuilles a des profondeurs differentes %s" % (a.libelle, sorted(profondeurs)))
    for i in range(1, len(elements)):
        if not ordre(elements[i - 1][0]) < ordre(elements[i][0]):
            erreur("%s : cles pas strictement croissantes (feuilles %d et %d) : %r puis %r"
                   % (a.libelle, elements[i - 1][2], elements[i][2], elements[i - 1][0], elements[i][0]))
    for i, (n, prec, suivant) in enumerate(feuilles):      # LE CHAINAGE DES FEUILLES
        attendu_p = feuilles[i - 1][0] if i > 0 else 0
        attendu_s = feuilles[i + 1][0] if i + 1 < len(feuilles) else 0
        if suivant != attendu_s:
            erreur("%s : feuille %d, suivant %d au lieu de %d" % (a.libelle, n, suivant, attendu_s))
        if prec != attendu_p:
            erreur("%s : feuille %d, precedent %d au lieu de %d" % (a.libelle, n, prec, attendu_p))
    libres = 0
    for n in range(1, a.utilises + 1):                    # TOUT NOEUD UTILISE EST DANS L'ARBRE OU LIBRE
        if n in vus:
            continue
        d = a.lit(n, premier)
        if d is None:
            erreur("%s : noeud %d (utilise) hors du fichier de l'arbre" % (a.libelle, n))
        elif entete(d)[0] != FREE:
            erreur("%s : noeud %d ni libre ni dans l'arbre" % (a.libelle, n))
        else:
            libres += 1
    a.dans_arbre, a.libres, a.hauteur = len(vus), libres, (max(profondeurs) + 1 if profondeurs else 0)
    return elements


def verifie(chemin, bavard=False, casse=False, liste=False, recolte=None):
    """recolte (LOT 6J) : UN DICTIONNAIRE QUI RECOIT, POUR CHAQUE PARTIE DE FICHIER, ( DOSSIER, NOM, PARTIE ) -> SON CONTENU
    (PARTIE 1 : DONNEES, 0 : RESSOURCES) ; LE COMPTE RENDU N'EST ALORS PAS ECRIT (scripts/verifie_ressources.py)"""
    del erreurs[:], remarques[:]
    image = open(chemin, "rb").read()
    if len(image) < 5 * BLOC:
        print("%s : image trop courte" % chemin)
        return 2
    v = image[2 * BLOC:3 * BLOC]
    if u16(v, 0) != 0x564D:
        print("%s : pas un volume KALINDA (type %04X au bloc 3)" % (chemin, u16(v, 0)))
        return 2
    info = 8
    lob_in_alb = u32(v, info + 32)
    nb_alb = u16(v, info + 38)
    libres_annonces = u16(v, info + 40)
    id_libre = s16(v, info + 42)
    nb_dossiers = s16(v, info + 48)
    nb_fichiers = s16(v, info + 50)
    premier = u32(v, 64)
    nom_volume = nom(v, 132)[0]
    if lob_in_alb != 1:
        erreur("bloc d'allocation de %d blocs logiques : seul 1 est verifie" % lob_in_alb)
    if nb_alb == 0 or (premier - 1 + nb_alb) * BLOC > len(image) or nb_alb > 4096:
        print("%s : %d blocs d'allocation a partir du bloc %d, hors de l'image" % (chemin, nb_alb, premier))
        return 2
    carte = image[3 * BLOC:4 * BLOC]
    marque = [bool(carte[(b - 1) // 8] >> ((b - 1) % 8) & 1) for b in range(1, nb_alb + 1)]

    xt = Arbre(image, v, 100, ID_EXTENSIONS, "extensions")
    cat = Arbre(image, v, 68, ID_CATALOGUE, "catalogue")

    proprietaire = {}                                     # BLOC D'ALLOCATION -> QUI LE TIENT

    def prend(debut, taille, qui):
        for b in range(debut, debut + taille):
            if b < 1 or b > nb_alb:
                erreur("%s : bloc d'allocation %d hors de 1 .. %d" % (qui, b, nb_alb))
                return
            if b in proprietaire:
                erreur("bloc d'allocation %d donne deux fois : %s et %s" % (b, proprietaire[b], qui))
            else:
                proprietaire[b] = qui

    # L'ARBRE DES EXTENSIONS NE DEPASSE PAS SON TRIPLET ; ON LE LIT DONC D'ABORD
    if sum(t for _, t in xt.extensions) != xt.blocs:
        erreur("extensions : %d blocs annonces, %d dans son triplet" % (xt.blocs, sum(t for _, t in xt.extensions)))
    if xt.utilises > xt.blocs:
        erreur("extensions : %d noeuds utilises sur %d" % (xt.utilises, xt.blocs))
    el_xt = parcours(xt, FORME_XT, premier, lambda k: k)

    suites = {}                                           # ( PARTIE, FICHIER ) -> [ ( PREMIER BLOC FICHIER, TRIPLET ) ]
    for k, d, _ in el_xt:
        if k == (0, 0, 1):                                # LA BUTEE POSEE PAR FORMAT
            continue
        suites.setdefault((k[0], k[1]), []).append((k[2], triplet(d, 0)))

    def complete(triple, partie, fichier, qui):
        """LES EXTENSIONS D'UNE PARTIE : LE TRIPLET DE TETE, PUIS CEUX DE L'ARBRE, QUI DOIVENT SE SUIVRE SANS TROU"""
        ext = []
        fini = False
        for debut, taille in triple:
            if taille == 0:
                fini = True
            elif fini:
                erreur("%s : extension apres une extension vide dans le triplet de tete" % qui)
            else:
                ext.append((debut, taille))
        cumul = sum(t for _, t in ext)
        for depart, tr in suites.pop((partie, fichier), []):
            if depart != cumul + 1:
                erreur("%s : triplet de l'arbre au bloc %d, attendu au bloc %d" % (qui, depart, cumul + 1))
            if tr[0][1] == 0:
                erreur("%s : triplet vide dans l'arbre des extensions" % qui)
            fini = False
            for debut, taille in tr:
                if taille == 0:
                    fini = True
                elif fini:
                    erreur("%s : extension apres une extension vide dans un triplet de l'arbre" % qui)
                else:
                    ext.append((debut, taille))
                    cumul += taille
        return ext

    cat.extensions = complete(cat.xtt, 1, ID_CATALOGUE, "catalogue")
    if sum(t for _, t in cat.extensions) != cat.blocs:
        erreur("catalogue : %d blocs annonces, %d dans ses extensions" % (cat.blocs, sum(t for _, t in cat.extensions)))
    if cat.utilises > cat.blocs:
        erreur("catalogue : %d noeuds utilises sur %d" % (cat.utilises, cat.blocs))
    for debut, taille in xt.extensions:
        prend(debut, taille, "arbre des extensions")
    for debut, taille in cat.extensions:
        prend(debut, taille, "arbre du catalogue")
    el_cat = parcours(cat, FORME_CAT, premier, ordre_cat)

    bureau = {}                                           # ( DOSSIER, NOM ) -> ENREGISTREMENT
    liens = {}                                            # DOSSIER -> ( PARENT, NOM )
    fiches = {}                                           # ( DOSSIER, FICHIER ) -> ENREGISTREMENT
    for k, d, n in el_cat:
        genre_feuille = d[60]
        if genre_feuille != k[1]:
            erreur("catalogue : cle de genre %d, enregistrement de genre %d (feuille %d)" % (k[1], genre_feuille, n))
            continue
        if k[1] == UP_LNK:
            liens[k[0]] = (s16(d, 0), nom(d, 4)[0])
        elif k[1] == DESK_REC:
            if k[3] > 31:
                erreur("catalogue : nom de longueur %d dans le dossier %d" % (k[3], k[0]))
            bureau[(k[0], k[2].decode("latin-1"))] = d
        else:
            fiches[(k[0], k[2])] = d

    contenu = {}                                          # DOSSIER -> NOMS
    for (dossier, n) in bureau:
        contenu.setdefault(dossier, []).append(n)
    ids = {}
    dossiers = fichiers = 0
    for (dossier, n), d in sorted(bureau.items()):
        qui = "%d:%s" % (dossier, n)
        est_dossier = d[0] == FOLDER_ELT
        valence = d[8]
        ident = s16(d, 32)
        if dossier != 0 and dossier not in liens:
            erreur("%s : dans un dossier sans lien remontant" % qui)
        if dossier != 0 and len(n) == 0:
            erreur("%s : nom vide" % qui)
        if ":" in n:
            erreur("%s : nom avec le separateur" % qui)
        if ident in ids:
            erreur("%s : identificateur %d deja pris par %s" % (qui, ident, ids[ident]))
        ids[ident] = qui
        if ident >= id_libre:
            erreur("%s : identificateur %d au-dela du prochain libre %d" % (qui, ident, id_libre))
        if est_dossier:
            dossiers += 1
            if ident not in liens:
                erreur("%s : dossier %d sans lien remontant" % (qui, ident))
            elif liens[ident] != (dossier, n):
                erreur("%s : lien remontant du dossier %d vers %r" % (qui, ident, liens[ident]))
            reel = len(contenu.get(ident, []))
            if valence != min(reel, 255):
                erreur("%s : valence %d pour %d element(s)" % (qui, valence, reel))
        else:
            fichiers += 1
            if (dossier, ident) not in fiches:
                erreur("%s : fichier %d sans enregistrement fichier" % (qui, ident))
    for ident, (parent, n) in liens.items():
        if ident == 0:
            continue
        if (parent, n) not in bureau or bureau[(parent, n)][0] != FOLDER_ELT or s16(bureau[(parent, n)], 32) != ident:
            erreur("lien remontant du dossier %d vers %d:%s, qui n'est pas ce dossier" % (ident, parent, n))
    for dossier, noms in contenu.items():                 # LES NOMS EGAUX A LA CASSE PRES
        vus = {}
        for n in noms:
            m = sans_casse(n)
            if m in vus:
                texte = "dossier %d : %r et %r ne different que par la casse" % (dossier, vus[m], n)
                if casse:
                    erreur(texte)
                else:
                    remarques.append(texte)
            vus[m] = n
    if dossiers - 2 != nb_dossiers:                       # FORMAT COMPTE 0 AVEC LA RACINE ET LA CORBEILLE
        erreur("%d dossier(s) annonce(s), %d au catalogue (racine et Corbeille a part)" % (nb_dossiers, dossiers - 2))
    if fichiers != nb_fichiers:
        erreur("%d fichier(s) annonce(s), %d au catalogue" % (nb_fichiers, fichiers))

    octets = BLOC * lob_in_alb
    for (dossier, ident), d in sorted(fiches.items()):
        noms = [n for (p, n), b in bureau.items() if p == dossier and b[0] == FILE_ELT and s16(b, 32) == ident]
        if not noms:
            erreur("enregistrement fichier %d du dossier %d sans enregistrement bureau" % (ident, dossier))
        qui = "%d:%s" % (dossier, noms[0] if noms else "?")
        for partie, o_leof, o_peof, o_xtt, libelle in ((1, 0, 4, 20, "donnees"), (0, 8, 12, 32, "ressources")):
            leof, peof = s32(d, o_leof), s32(d, o_peof)
            ext = complete(triplet(d, o_xtt), partie, ident, "%s (%s)" % (qui, libelle))
            blocs = sum(t for _, t in ext)
            if leof < 0 or leof > peof:
                erreur("%s (%s) : fin logique %d, fin physique %d" % (qui, libelle, leof, peof))
            if blocs * octets != peof:
                erreur("%s (%s) : fin physique %d pour %d bloc(s)" % (qui, libelle, peof, blocs))
            for debut, taille in ext:
                prend(debut, taille, "%s (%s)" % (qui, libelle))
            if recolte is not None and noms:
                brut = b"".join(image[(premier + b - 2) * BLOC:(premier + b - 2 + t) * BLOC] for b, t in ext)
                recolte[(dossier, noms[0], partie)] = brut[:max(0, min(leof, len(brut)))]
    for (partie, ident), tr in suites.items():
        erreur("arbre des extensions : %d triplet(s) du fichier %d (%s) sans fichier"
               % (len(tr), ident, "donnees" if partie else "ressources"))
        for _, t in tr:
            for debut, taille in t:
                if taille:
                    prend(debut, taille, "triplet orphelin du fichier %d" % ident)

    perdus = [b for b in range(1, nb_alb + 1) if marque[b - 1] and b not in proprietaire]
    nus = [b for b in range(1, nb_alb + 1) if not marque[b - 1] and b in proprietaire]
    if perdus:
        erreur("%d bloc(s) marque(s) occupe(s) sans proprietaire : %s" % (len(perdus), perdus[:12]))
    if nus:
        erreur("%d bloc(s) tenu(s) par un fichier et marque(s) libre(s) : %s ; par exemple %s"
               % (len(nus), nus[:12], proprietaire[nus[0]]))
    libres = marque.count(False)
    if libres != libres_annonces:
        erreur("%d bloc(s) libre(s) annonce(s), %d dans la carte" % (libres_annonces, libres))

    if bavard or liste:
        print("VOLUME %s : %d blocs d'allocation, %d libres ; %d dossier(s), %d fichier(s) ; prochain identificateur %d"
              % (nom_volume, nb_alb, libres, dossiers, fichiers, id_libre))
        for a in (cat, xt):
            print("  %-10s : racine %d, hauteur %d, %d noeud(s) dans l'arbre, %d libre(s), %d utilises sur %d ; extensions %s"
                  % (a.libelle, a.racine, a.hauteur, a.dans_arbre, a.libres, a.utilises, a.blocs, a.extensions))
        print("  triplets dans l'arbre des extensions : %d" % (len(el_xt) - 1))
    if liste:
        for (dossier, n), d in sorted(bureau.items()):
            if d[0] == FOLDER_ELT:
                print("  %5d  %-32s dossier %d, valence %d" % (dossier, n, s16(d, 32), d[8]))
            else:
                f = fiches.get((dossier, s16(d, 32)))
                tailles = "?" if f is None else "donnees %d/%d, ressources %d/%d" % (s32(f, 0), s32(f, 4), s32(f, 8), s32(f, 12))
                print("  %5d  %-32s fichier %d, %s" % (dossier, n, s16(d, 32), tailles))
    if recolte is not None:
        return 1 if erreurs else 0
    for r in remarques:
        print("REMARQUE  " + r)
    for e in erreurs:
        print("DEFAUT    " + e)
    if erreurs:
        print("%s : %d DEFAUT(S)" % (chemin, len(erreurs)))
        return 1
    print("%s : VOLUME COHERENT (%s)" % (chemin, nom_volume))
    return 0


if __name__ == "__main__":
    arguments = [a for a in sys.argv[1:] if not a.startswith("-")]
    options = "".join(a for a in sys.argv[1:] if a.startswith("-"))
    if len(arguments) != 1:
        print("USAGE : verifie_volume.py IMAGE [-v] [-c] [-l]")
        sys.exit(2)
    sys.exit(verifie(arguments[0], "v" in options, "c" in options, "l" in options))
