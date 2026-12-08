#!/usr/bin/env python3
"""VERIFIE_POLICES.PY SOURCE [POLICE:CODE ...] : les polices de la "ROM" (kalinda-resources-impl.adb), lues dans le source, controlees sur les
regles que DRAW applique (STD_PROCS.GLYPHE) : en-tete, table des emplacements, table des decalages et largeurs, image."""
import re, sys
t = open(sys.argv[1], encoding='latin-1').read()
def nombre(s): return int(s)
polices = re.findall(r'FONT_REC_(\w+)\s*=>\s*\(\s*(.*?)\n\s*\),\s*\n\s*(?:T_\d+|ROM_|\))', t, re.S)
def champs(nom):
    i = t.index('FONT_REC_%s\t=> (' % nom) if ('FONT_REC_%s\t=> (' % nom) in t else t.index('FONT_REC_%s ' % nom)
    j = t.index('OW_TABLE', i)
    k = t.index(')\n', t.index('(', j) + 1)
    # fin de OW_TABLE : la parenthese qui ferme
    depth = 0; p = t.index('(', j)
    for q in range(p, len(t)):
        if t[q] == '(': depth += 1
        elif t[q] == ')':
            depth -= 1
            if depth == 0: break
    bloc = t[i:q + 1]
    H = {}
    for c in ('COL', 'F_RECT_HEIGHT', 'WID_MAX', 'KERN_MAX', 'F_RECT_WIDTH', 'ASCENT', 'DESCENT', 'LEADING'):
        H[c] = int(re.search(r'\b%s\s*=>\s*(-?\d+)' % c, bloc).group(1))
    H['FNT_TYPE'] = re.search(r'FNT_TYPE\s*=>\s*FONTS\.(\w+)', bloc).group(1)
    H['FIRST'] = int(re.search(r'FIRST_CHAR\s*=>\s*CHAR\'VAL\(\s*(\d+)', bloc).group(1))
    H['LAST'] = int(re.search(r'LAST_CHAR\s*=>\s*CHAR\'VAL\(\s*(\d+)', bloc).group(1))
    bi = bloc[bloc.index('BIT_IMAGE'):bloc.index('LOC_TABLE')]
    corps = re.sub(r'\s', '', bi[bi.index('(') + 1:])
    lignes = re.findall(r'\(([ON,]+)\)', corps)
    img = [l.replace(',', '') for l in lignes]
    lt = bloc[bloc.index('LOC_TABLE'):bloc.index('OW_TABLE')]
    loc = [int(x) for x in re.findall(r'-?\d+', lt[lt.index('('):])]
    ow = [(int(a), int(b)) for a, b in re.findall(r'\(\s*(-?\d+)\s*,\s*(-?\d+)\s*\)', bloc[bloc.index('OW_TABLE'):])]
    return H, img, loc, ow
noms = re.findall(r'subtype\s+TFONT_REC_(\w+)\s+is', t)
total = 0
for nom in noms:
    H, img, loc, ow = champs(nom)
    D = []; R = []
    n = H['LAST'] - H['FIRST'] + 1
    def defaut(s): D.append(s)
    if len(img) != H['F_RECT_HEIGHT']: defaut('image : %d lignes au lieu de %d' % (len(img), H['F_RECT_HEIGHT']))
    for r, l in enumerate(img):
        if len(l) != H['COL']: defaut('image : ligne %d de %d colonnes au lieu de %d' % (r, len(l), H['COL']))
    if len(loc) != n: defaut('LOC_TABLE : %d valeurs au lieu de %d' % (len(loc), n))
    if len(ow) != n: defaut('OW_TABLE : %d couples au lieu de %d' % (len(ow), n))
    if H['ASCENT'] + H['DESCENT'] != H['F_RECT_HEIGHT']:
        defaut('ASCENT + DESCENT = %d, F_RECT_HEIGHT = %d' % (H['ASCENT'] + H['DESCENT'], H['F_RECT_HEIGHT']))
    present = [i for i in range(n) if ow[i] != (-1, -1)]
    # largeur de dessin selon GLYPHE
    def larg(i):
        L = H['COL'] - loc[i]
        for j in range(i + 1, n):
            if loc[j] != -1: L = loc[j] - loc[i]; break
        return max(L, 0) if loc[i] >= 0 else 0
    for i in range(n - 1):
        if loc[i + 1] < loc[i]: defaut('LOC_TABLE decroit en %d (%d -> %d)' % (i + 1, loc[i], loc[i + 1]))
    for i in range(n):
        if not (0 <= loc[i] <= H['COL']): defaut('LOC_TABLE( %d ) = %d hors de 0 .. COL' % (i, loc[i]))
    # un caractere absent doit avoir un dessin vide (sinon GLYPHE le compte au precedent)
    for i in range(n):
        if ow[i] == (-1, -1) and larg(i) != 0: defaut('caractere %d absent mais %d colonnes de dessin' % (i, larg(i)))
        if ow[i] != (-1, -1) and ow[i][1] < 0: defaut('caractere %d : avance negative %s' % (i, ow[i]))
        if ow[i] != (-1, -1) and ow[i][0] < 0: R.append('caractere %d : decalage %d (un crenage : DRAW trace a la plume + KERN_MAX + decalage)' % (i, ow[i][0]))
    largeurs = [ow[i][1] for i in present]
    if max(largeurs) != H['WID_MAX']: defaut('WID_MAX = %d, la plus grande avance est %d' % (H['WID_MAX'], max(largeurs)))
    kmin = min(ow[i][0] for i in present)
    if H['KERN_MAX'] != 0 and kmin != 0: pass
    dmax = max(larg(i) for i in present)
    if dmax != H['F_RECT_WIDTH']: defaut('F_RECT_WIDTH = %d, le plus large dessin fait %d' % (H['F_RECT_WIDTH'], dmax))
    # le dessin tient dans l'avance ? (debordement a droite : decalage + largeur du dessin > avance + 1)
    for i in present:
        if ow[i][0] + H['KERN_MAX'] + larg(i) > ow[i][1] + 1 and larg(i) > 0:
            defaut('caractere %d (%s) : dessin de %d colonnes au decalage %d depasse l\'avance %d' % (i, repr(chr(i)) if 32 <= i < 127 else i, larg(i), ow[i][0], ow[i][1]))
    # encre hors des dessins : colonnes non couvertes
    couvert = [False] * H['COL']
    for i in present:
        for c in range(loc[i], min(loc[i] + larg(i), H['COL'])): couvert[c] = True
    perdues = [c for c in range(H['COL']) if not couvert[c] and any(l[c] != 'O' for l in img if c < len(l))]
    if perdues: defaut('%d colonne(s) d\'encre n\'appartiennent a aucun caractere present : %s' % (len(perdues), perdues[:12]))
    vides = [i for i in present if larg(i) > 0 and not any(img[r][c] != 'O' for r in range(len(img)) for c in range(loc[i], loc[i] + larg(i)))]
    fixe = len(set(largeurs)) == 1
    if fixe and H['FNT_TYPE'] != 'LARGEURFIXE': defaut('toutes les avances valent %d mais FNT_TYPE = %s' % (largeurs[0], H['FNT_TYPE']))
    if not fixe and H['FNT_TYPE'] == 'LARGEURFIXE': defaut('FNT_TYPE = LARGEURFIXE mais avances %s' % sorted(set(largeurs)))
    if ow[n - 1] == (-1, -1): defaut('le dernier caractere (symbole manquant) est absent')
    print('%-12s %d..%d, %d presents, %d x %d, avances %s, %s ; dessins vides : %s' % (nom, H['FIRST'], H['LAST'], len(present), H['COL'], H['F_RECT_HEIGHT'], sorted(set(largeurs)), H['FNT_TYPE'], vides[:20]))
    for d in D: print('  DEFAUT', d)
    for r in R: print('  REMARQUE', r)
    total += len(D)
print('POLICES :', len(noms), ';', total, 'DEFAUT(S)')
if len(sys.argv) <= 2:
    sys.exit(1 if total else 0)

def montre(nom, code, marge=2):
    H, img, loc, ow = champs(nom)
    n = len(loc)
    L = H['COL'] - loc[code]
    for j in range(code + 1, n):
        if loc[j] != -1: L = loc[j] - loc[code]; break
    print('%s %d : emplacement %d, largeur de dessin %d, decalage %d, avance %d' % (nom, code, loc[code], L, ow[code][0], ow[code][1]))
    for r, l in enumerate(img):
        print('   %2d %s|%s|%s' % (r, l[max(loc[code] - marge, 0):loc[code]].replace('O', '.').replace('N', '#'),
              l[loc[code]:loc[code] + L].replace('O', '.').replace('N', '#'), l[loc[code] + L:loc[code] + L + marge].replace('O', '.').replace('N', '#')))
if len(sys.argv) > 2:
    for a in sys.argv[2:]:
        nom, code = a.split(':')
        montre(nom, int(code))
