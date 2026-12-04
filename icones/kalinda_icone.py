#!/usr/bin/env python3
"""
kalinda_icone.py -- conversion icone KALINDA <-> SVG / PBM

Structure Ada (agregat) :
	NOM	=> (
		D => ( 32 lignes de 32 O/N ),
		MSK=> ( 32 lignes de 32 O/N )
	),
O = pixel blanc, N = pixel noir.

SVG : format de pixeltosvg.vercel.app, un <rect> 1x1 par pixel noir,
fill="currentColor", viewBox 0 0 32 32.
PBM : P1 texte (export GIMP « ASCII »), 1 = noir ; P4 binaire lu aussi.

Usage :
  kalinda_icone.py vers-svg ICONES.txt [-n NOM] [-o D.svg] [--masque-image MSK.svg]
  kalinda_icone.py vers-pbm ICONES.txt [-n NOM] [-o D.pbm] [--masque-image MSK.pbm]
  kalinda_icone.py vers-ada D.svg|D.pbm -n NOM [-o ICONE.txt]
                   [--masque auto|FICHIER.svg|FICHIER.pbm|FICHIER.txt]
  kalinda_icone.py apercu FICHIER [-n NOM]

Masque en retour (vers-ada) :
  auto (defaut)  remplissage depuis le bord : tout pixel blanc non atteignable
                 depuis l'exterieur en 4-connexite est dans le masque
                 (comme l'auto-masque de ResEdit)
  FICHIER.svg    masque dessine a part (ou .pbm)
  FICHIER.txt    masque repris de la structure Ada existante (meme NOM)

Python 3 standard, aucune dependance.
"""

import argparse
import re
import sys
import xml.etree.ElementTree as ET

TAILLE = 32

# ---------------------------------------------------------------------------
# Lecture de la structure Ada
# ---------------------------------------------------------------------------

_LIGNE = re.compile(
          r"\(\s*([ON](?:\s*,\s*[ON]){%d})\s*\)" % (TAILLE - 1), re.IGNORECASE)


def _lignes(texte, quoi, nom):
	lignes = []
	for m in _LIGNE.finditer(texte):
		vals = [c.strip().upper() == "N" for c in m.group(1).split(",")]
		lignes.append(vals)
	if len(lignes) != TAILLE:
		sys.exit("erreur : %s de %s a %d lignes au lieu de %d"
		         % (quoi, nom, len(lignes), TAILLE))
	return lignes


def lire_ada(chemin):
	"""Renvoie {NOM: (D, MSK)} pour toutes les icones du fichier."""
	with open(chemin, encoding="utf-8") as f:
		texte = f.read()
	# retirer les commentaires Ada
	texte = re.sub(r"--[^\n]*", "", texte)
	icones = {}
	# Les sous-agregats D et MSK contiennent des parentheses : on decoupe
	# a la main plutot que par une seule expression reguliere.
	for m in re.finditer(r"(\w+)\s*=>\s*\(\s*D\s*=>\s*\(", texte, re.IGNORECASE):
		nom = m.group(1).upper()
		debut_d = m.end()
		m_msk = re.compile(r"MSK\s*=>\s*\(", re.IGNORECASE).search(texte, debut_d)
		if not m_msk:
			sys.exit("erreur : MSK introuvable pour %s" % nom)
		d = _lignes(texte[debut_d:m_msk.start()], "D", nom)
		reste = texte[m_msk.end():]
		msk = []
		for lm in _LIGNE.finditer(reste):
			msk.append([c.strip().upper() == "N" for c in lm.group(1).split(",")])
			if len(msk) == TAILLE:
				break
		if len(msk) != TAILLE:
			sys.exit("erreur : MSK de %s a %d lignes au lieu de %d"
			         % (nom, len(msk), TAILLE))
		icones[nom] = (d, msk)
	if not icones:
		sys.exit("erreur : aucune icone 'NOM => ( D => (...), MSK => (...) )' "
		         "dans %s" % chemin)
	return icones


def choisir(icones, nom, chemin):
	if nom:
		nom = nom.upper()
		if nom not in icones:
			sys.exit("erreur : %s absent de %s (presentes : %s)"
			         % (nom, chemin, ", ".join(icones)))
		return nom, icones[nom]
	if len(icones) > 1:
		sys.exit("erreur : plusieurs icones dans %s, preciser -n parmi : %s"
		         % (chemin, ", ".join(icones)))
	nom = next(iter(icones))
	return nom, icones[nom]


# ---------------------------------------------------------------------------
# Ecriture de la structure Ada
# ---------------------------------------------------------------------------

def _bloc(grille, retrait):
	sortie = []
	for i, ligne in enumerate(grille):
		fin = "," if i < TAILLE - 1 else ""
		sortie.append(retrait + "(" + ",".join("N" if p else "O" for p in ligne)
		              + ")" + fin)
	return sortie


def ecrire_ada(nom, d, msk, retrait="\t", final=","):
	r = retrait
	lignes = [r + nom + "\t=> (",
	          r + "\tD => ("]
	lignes += _bloc(d, r)
	lignes += [r + "),",
	           r + "\tMSK=> ("]
	lignes += _bloc(msk, r)
	lignes += [r + ")",
	           r + ")" + final]
	return "\n".join(lignes) + "\n"


# ---------------------------------------------------------------------------
# SVG
# ---------------------------------------------------------------------------

def ecrire_svg(grille):
	sortie = ['<svg width="%d" height="%d" viewBox="0 0 %d %d" '
	          'xmlns="http://www.w3.org/2000/svg">' % ((TAILLE,) * 4)]
	for y in range(TAILLE):
		for x in range(TAILLE):
			if grille[y][x]:
				sortie.append('  <rect x="%d" y="%d" width="1" height="1" '
				              'fill="currentColor"/>' % (x, y))
	sortie.append("</svg>")
	return "\n".join(sortie) + "\n"


_BLANCS = {"#fff", "#ffffff", "white", "none", "transparent",
           "rgb(255,255,255)"}


def _num(v, defaut=0.0):
	if v is None:
		return defaut
	return float(re.match(r"\s*([-+0-9.eE]+)", v).group(1))


def _remplissage(el):
	fill = el.get("fill")
	style = el.get("style") or ""
	m = re.search(r"fill\s*:\s*([^;]+)", style)
	if m:
		fill = m.group(1)
	return (fill or "black").strip().lower().replace(" ", "")


def lire_svg(chemin):
	"""Grille 32x32 : vrai = pixel noir. Tout rect non blanc est noir."""
	racine = ET.parse(chemin).getroot()
	vb = racine.get("viewBox")
	if vb:
		vx, vy, vw, vh = (float(t) for t in re.split(r"[\s,]+", vb.strip()))
	else:
		vx, vy = 0.0, 0.0
		vw, vh = _num(racine.get("width"), TAILLE), _num(racine.get("height"), TAILLE)
	ex, ey = vw / TAILLE, vh / TAILLE          # unites SVG par pixel
	grille = [[False] * TAILLE for _ in range(TAILLE)]
	ignores = set()
	for el in racine.iter():
		tag = el.tag.split("}")[-1]
		if el.get("transform"):
			ignores.add(tag + "[transform]")
		if tag != "rect":
			if tag in ("path", "polygon", "circle", "ellipse", "line", "polyline",
			           "image", "use"):
				ignores.add(tag)
			continue
		if _remplissage(el) in _BLANCS:
			continue
		x0 = (_num(el.get("x")) - vx) / ex
		y0 = (_num(el.get("y")) - vy) / ey
		x1 = x0 + _num(el.get("width")) / ex
		y1 = y0 + _num(el.get("height")) / ey
		# un rect peut couvrir plusieurs pixels : on prend les centres couverts
		for y in range(TAILLE):
			if not (y0 <= y + 0.5 < y1):
				continue
			for x in range(TAILLE):
				if x0 <= x + 0.5 < x1:
					grille[y][x] = True
	if ignores:
		print("attention : elements non pris en compte dans %s : %s"
		      % (chemin, ", ".join(sorted(ignores))), file=sys.stderr)
	return grille


# ---------------------------------------------------------------------------
# PBM (P1 texte, ex. export GIMP ; P4 binaire accepte en lecture) : 1 = noir
# ---------------------------------------------------------------------------

def lire_pbm(chemin):
	with open(chemin, "rb") as f:
		brut = f.read()
	jetons = []
	pos = 0
	# en-tete : magique, largeur, hauteur (commentaires # possibles)
	while len(jetons) < 3:
		m = re.compile(rb"\s*(#[^\n]*\n|\S+)").match(brut, pos)
		if not m:
			sys.exit("erreur : en-tete PBM incomplet dans %s" % chemin)
		pos = m.end()
		if not m.group(1).startswith(b"#"):
			jetons.append(m.group(1).decode())
	magique, larg, haut = jetons[0], int(jetons[1]), int(jetons[2])
	if (larg, haut) != (TAILLE, TAILLE):
		sys.exit("erreur : %s fait %dx%d au lieu de %dx%d"
		         % (chemin, larg, haut, TAILLE, TAILLE))
	if magique == "P1":
		corps = re.sub(rb"#[^\n]*", b"", brut[pos:])
		bits = [c == ord("1") for c in corps if c in b"01"]
	elif magique == "P4":
		corps = brut[pos + 1:]
		par_ligne = (TAILLE + 7) // 8
		bits = []
		for y in range(TAILLE):
			octets = corps[y * par_ligne:(y + 1) * par_ligne]
			for x in range(TAILLE):
				bits.append(bool(octets[x // 8] >> (7 - x % 8) & 1))
	else:
		sys.exit("erreur : %s n'est pas un PBM (P1/P4)" % chemin)
	if len(bits) < TAILLE * TAILLE:
		sys.exit("erreur : %s contient %d pixels au lieu de %d"
		         % (chemin, len(bits), TAILLE * TAILLE))
	return [bits[y * TAILLE:(y + 1) * TAILLE] for y in range(TAILLE)]


def ecrire_pbm(grille):
	sortie = ["P1", "# KALINDA kalinda_icone.py", "%d %d" % (TAILLE, TAILLE)]
	for ligne in grille:
		sortie.append(" ".join("1" if p else "0" for p in ligne))
	return "\n".join(sortie) + "\n"


def lire_image(chemin):
	"""SVG ou PBM selon l'extension."""
	if chemin.lower().endswith((".pbm", ".pnm")):
		return lire_pbm(chemin)
	return lire_svg(chemin)


def _est_image(chemin):
	return chemin.lower().endswith((".svg", ".pbm", ".pnm"))


def ecrire_image(chemin, grille):
	with open(chemin, "w", encoding="ascii") as f:
		if chemin.lower().endswith((".pbm", ".pnm")):
			f.write(ecrire_pbm(grille))
		else:
			f.write(ecrire_svg(grille))


# ---------------------------------------------------------------------------
# Masque automatique
# ---------------------------------------------------------------------------

def masque_auto(d):
	"""Exterieur = blancs atteints depuis le bord en 4-connexite ;
	masque = tout le reste."""
	dehors = [[False] * TAILLE for _ in range(TAILLE)]
	pile = [(x, y) for y in range(TAILLE) for x in range(TAILLE)
	        if (x in (0, TAILLE - 1) or y in (0, TAILLE - 1)) and not d[y][x]]
	while pile:
		x, y = pile.pop()
		if dehors[y][x] or d[y][x]:
			continue
		dehors[y][x] = True
		for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
			if 0 <= nx < TAILLE and 0 <= ny < TAILLE and not dehors[ny][nx]:
				pile.append((nx, ny))
	return [[not dehors[y][x] for x in range(TAILLE)] for y in range(TAILLE)]


def differences(a, b):
	return [(x, y) for y in range(TAILLE) for x in range(TAILLE)
	        if a[y][x] != b[y][x]]


# ---------------------------------------------------------------------------
# Apercu texte
# ---------------------------------------------------------------------------

def apercu(d, msk=None):
	sortie = []
	for y in range(TAILLE):
		g = "".join("#" if p else "." for p in d[y])
		if msk is not None:
			g += "   " + "".join("#" if p else "." for p in msk[y])
		sortie.append("%2d  %s" % (y, g))
	return "\n".join(sortie)


# ---------------------------------------------------------------------------
# Commandes
# ---------------------------------------------------------------------------

def cmd_vers_svg(a):
	nom, (d, msk) = choisir(lire_ada(a.source), a.nom, a.source)
	sortie = a.sortie or nom.lower() + a.ext
	ecrire_image(sortie, d)
	print("%s : D -> %s" % (nom, sortie))
	if a.masque_image:
		ecrire_image(a.masque_image, msk)
		print("%s : MSK -> %s" % (nom, a.masque_image))
	diff = differences(msk, masque_auto(d))
	if diff:
		print("note : le MSK de %s differe du masque automatique en %d pixel(s) "
		      "(x,y) : %s" % (nom, len(diff), " ".join("(%d,%d)" % p for p in diff)))


def cmd_vers_ada(a):
	d = lire_image(a.source)
	if a.masque == "auto":
		msk = masque_auto(d)
	elif _est_image(a.masque):
		msk = lire_image(a.masque)
	else:
		_, (_, msk) = choisir(lire_ada(a.masque), a.nom, a.masque)
	hors = [(x, y) for y in range(TAILLE) for x in range(TAILLE)
	        if d[y][x] and not msk[y][x]]
	if hors:
		print("attention : %d pixel(s) noir(s) hors du masque : %s"
		      % (len(hors), " ".join("(%d,%d)" % p for p in hors)), file=sys.stderr)
	retrait = a.retrait.replace("\\t", "\t")
	texte = ecrire_ada(a.nom.upper(), d, msk, retrait,
	                   "" if a.sans_virgule else ",")
	if a.sortie:
		with open(a.sortie, "w", encoding="utf-8") as f:
			f.write(texte)
		print("%s -> %s (masque : %s)" % (a.source, a.sortie, a.masque),
		      file=sys.stderr)
	else:
		sys.stdout.write(texte)


def cmd_apercu(a):
	if _est_image(a.source):
		d = lire_image(a.source)
		print(apercu(d, masque_auto(d)))
		print("(gauche : dessin, droite : masque automatique)")
	else:
		nom, (d, msk) = choisir(lire_ada(a.source), a.nom, a.source)
		print(nom)
		print(apercu(d, msk))
		print("(gauche : D, droite : MSK)")


def main():
	p = argparse.ArgumentParser(
	          description="Conversion icone KALINDA (agregat Ada O/N) <-> SVG")
	s = p.add_subparsers(dest="cmd", required=True)

	for cmd, ext in (("vers-svg", ".svg"), ("vers-pbm", ".pbm")):
		v = s.add_parser(cmd, help="structure Ada -> " + ext[1:].upper())
		v.add_argument("source")
		v.add_argument("-n", "--nom", help="icone a extraire si le fichier en a plusieurs")
		v.add_argument("-o", "--sortie",
		               help="image du dessin, .svg ou .pbm (defaut : nom%s)" % ext)
		v.add_argument("--masque-image", "--masque-svg", dest="masque_image",
		               help="ecrire aussi le MSK dans cette image (.svg ou .pbm)")
		v.set_defaults(f=cmd_vers_svg, ext=ext)

	r = s.add_parser("vers-ada", help="SVG ou PBM -> structure Ada")
	r.add_argument("source")
	r.add_argument("-n", "--nom", required=True, help="nom Ada, ex. ICON_FOLDER")
	r.add_argument("-o", "--sortie", help="fichier texte (defaut : sortie standard)")
	r.add_argument("--masque", default="auto",
	               help="auto | masque.svg | masque.pbm | structure.txt (defaut : auto)")
	r.add_argument("--retrait", default="\\t",
	               help="prefixe de chaque ligne (defaut : une tabulation)")
	r.add_argument("--sans-virgule", action="store_true",
	               help="pas de virgule apres la derniere parenthese")
	r.set_defaults(f=cmd_vers_ada)

	q = s.add_parser("apercu", help="affichage texte d'un .svg, .pbm ou d'une structure")
	q.add_argument("source")
	q.add_argument("-n", "--nom")
	q.set_defaults(f=cmd_apercu)

	a = p.parse_args()
	a.f(a)


if __name__ == "__main__":
	main()
