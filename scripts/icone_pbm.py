#!/usr/bin/env python3
#         ICONE_PBM.PY      UNE ICONE 32 x 32 EN PBM (P1 TEXTE OU P4 BINAIRE) -> 64 LIGNES DE 32 CARACTERES 0/1 (LOT 4C)
#
#         USAGE       scripts/icone_pbm.py ICONE.pbm [MASQUE.pbm]
#         SORTIE      32 LIGNES POUR L'IMAGE, PUIS 32 POUR LE MASQUE (1 = NOIR), CE QUE LIT pose_appli
#         LE MASQUE EST LU DANS MASQUE.pbm S'IL EST DONNE ; SINON IL EST CALCULE : TOUT CE QUI N'EST PAS ATTEINT
#         DEPUIS LE BORD EN PASSANT PAR DES PIXELS BLANCS (LA SILHOUETTE PLEINE DE L'ICONE).

import sys

def lit_pbm(chemin):
	donnees = open(chemin, "rb").read()
	mots, i = [], 0
	def mot():
		nonlocal i
		while i < len(donnees):
			c = donnees[i:i + 1]
			if c == b"#":
				while i < len(donnees) and donnees[i:i + 1] not in (b"\n", b"\r"):
					i += 1
			elif c.isspace():
				i += 1
			else:
				break
		debut = i
		while i < len(donnees) and not donnees[i:i + 1].isspace() and donnees[i:i + 1] != b"#":
			i += 1
		return donnees[debut:i]
	magique = mot()
	largeur, hauteur = int(mot()), int(mot())
	if (largeur, hauteur) != (32, 32):
		sys.exit(f"{chemin} : {largeur} x {hauteur}, IL FAUT 32 x 32")
	if magique == b"P1":
		bits = []
		while len(bits) < 32 * 32:
			while i < len(donnees) and donnees[i:i + 1] not in (b"0", b"1"):
				if donnees[i:i + 1] == b"#":
					while i < len(donnees) and donnees[i:i + 1] not in (b"\n", b"\r"):
						i += 1
				else:
					i += 1
			if i >= len(donnees):
				sys.exit(f"{chemin} : DONNEES INCOMPLETES")
			bits.append(donnees[i:i + 1] == b"1")
			i += 1
	elif magique == b"P4":
		i += 1                                                                  # UN SEUL BLANC APRES LA HAUTEUR
		octets = donnees[i:i + 32 * 4]
		if len(octets) < 128:
			sys.exit(f"{chemin} : DONNEES INCOMPLETES")
		bits = [bool(octets[l * 4 + c // 8] >> (7 - c % 8) & 1) for l in range(32) for c in range(32)]
	else:
		sys.exit(f"{chemin} : PAS UN PBM (P1 OU P4)")
	return [bits[l * 32:(l + 1) * 32] for l in range(32)]

def masque_plein(image):
	dehors = [[False] * 32 for _ in range(32)]
	pile = [(l, c) for l in range(32) for c in range(32) if (l in (0, 31) or c in (0, 31)) and not image[l][c]]
	while pile:
		l, c = pile.pop()
		if dehors[l][c] or image[l][c]:
			continue
		dehors[l][c] = True
		for dl, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
			if 0 <= l + dl < 32 and 0 <= c + dc < 32:
				pile.append((l + dl, c + dc))
	return [[not dehors[l][c] for c in range(32)] for l in range(32)]

if len(sys.argv) not in (2, 3):
	sys.exit("USAGE : icone_pbm.py ICONE.pbm [MASQUE.pbm]")
image = lit_pbm(sys.argv[1])
masque = lit_pbm(sys.argv[2]) if len(sys.argv) == 3 else masque_plein(image)
for plan in (image, masque):
	for ligne in plan:
		print("".join("1" if b else "0" for b in ligne))
