#!/usr/bin/env python3
#         REPARE_VOLUME_LOT0.PY     REPARATION DES VOLUMES ISSUS DU FA.xz DU LOT 0 (LOT 4A)
#
#         LE VOLUME DE REFERENCE DU LOT 0 EST ANTERIEUR A LA CORRECTION DU LOT 2D QUI MARQUE OCCUPE LE PREMIER BLOC
#         D'UNE EXTENSION : SA CARTE D'ALLOCATION DONNE LIBRE LE BLOC 45, PREMIER BLOC DE LA PARTIE RESSOURCES DE
#         Desktop (BLOCS 45 A 109). LA PREMIERE ECRITURE D'UN FICHIER LE REPRENAIT ET DETRUISAIT Desktop.
#
#         LE SCRIPT RECONNAIT CE DEFAUT (BLOCS 1 A 44 OCCUPES, 45 LIBRE, 46 A 109 OCCUPES), MARQUE LE BLOC 45 OCCUPE
#         ET RECOMPTE LES BLOCS LIBRES. IL NE TOUCHE A RIEN D'AUTRE, ET A RIEN SI LE DEFAUT N'Y EST PAS.
#
#         USAGE       scripts/repare_volume_lot0.py FA          (VOLUME BRUT)
#                     scripts/repare_volume_lot0.py FA.xz       (VOLUME COMPRIME, RECOMPRIME SUR PLACE)
#
#         FORMAT      BLOC 3 (OCTET 1024) : INFORMATIONS DU VOLUME, SIGNATURE "MV" ; NBOFALB EN 1070, NBOFFREEALB EN 1072
#                     (16 BITS, PETIT BOUTIEN). BLOC 4 (OCTET 1536) : CARTE, UN BIT PAR BLOC D'ALLOCATION, LE BLOC 1
#                     DANS LE BIT DE POIDS FAIBLE DU PREMIER OCTET.

import lzma, struct, sys

def bit(carte, b):
	return (carte[(b - 1) // 8] >> ((b - 1) % 8)) & 1

def repare(v):
	if v[1024:1026] != b"MV":
		return v, "PAS UN VOLUME KALINDA (SIGNATURE MV ABSENTE)"
	nbofalb, libres = struct.unpack_from("<HH", v, 1070)
	carte = bytearray(v[1536:1536 + (nbofalb + 7) // 8])
	defaut = all(bit(carte, b) for b in range(1, 45)) and not bit(carte, 45) and all(bit(carte, b) for b in range(46, 110))
	if defaut:
		carte[44 // 8] |= 1 << (44 % 8)
	occupes = sum(bit(carte, b) for b in range(1, nbofalb + 1))
	v = bytearray(v)
	v[1536:1536 + len(carte)] = carte
	struct.pack_into("<H", v, 1072, nbofalb - occupes)
	etat = ("BLOC 45 MARQUE OCCUPE" if defaut else "BLOC 45 SANS DEFAUT") + \
	       ", BLOCS LIBRES %d (LE VOLUME EN ANNONCAIT %d)" % (nbofalb - occupes, libres)
	return bytes(v), etat

def main(chemin):
	comprime = chemin.endswith(".xz")
	v = lzma.open(chemin).read() if comprime else open(chemin, "rb").read()
	v2, etat = repare(v)
	if v2 != v:
		if comprime:
			with lzma.open(chemin, "wb", preset=9) as f:
				f.write(v2)
		else:
			open(chemin, "r+b").write(v2)
	print(chemin + " : " + etat)

if __name__ == "__main__":
	if len(sys.argv) != 2:
		sys.exit("USAGE : repare_volume_lot0.py VOLUME|VOLUME.xz")
	main(sys.argv[1])
