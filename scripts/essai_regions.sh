#!/bin/bash
#         ESSAI_REGIONS.SH  BANC DU CALCUL DES REGIONS DE DRAW (LOT 6B), SANS BUREAU
#
#         CONSTRUIT src/essais/essai_regions.adb AVEC LES SOURCES DE LA CIBLE X11 (ADA 83, COMME LE SYSTEME), PUIS LE
#         JOUE SOUS XVFB SUR LES GRAINES PREMIERE .. PREMIERE + NB_GRAINES - 1. LES PARAMETRES PASSENT PAR LE FICHIER
#         ESSAI_REGIONS.PARAM (L'ENTREE STANDARD EST CELLE DU LECTEUR DE DISQUETTES). LE PROGRAMME EST ARRETE APRES SON
#         BILAN : LA TACHE X11_INPUT.LISTEN NE S'ARRETE QU'APRES UNE PREMIERE ENTREE. CODE DE SORTIE 0 SI AUCUN ECHEC.
#
#         USAGE       scripts/essai_regions.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] (PAR DEFAUT 20, 2000, 1)
#         PAQUETS     xvfb ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
NB=${1:-20}; OPS=${2:-2000}; PREMIERE=${3:-1}
ECRAN=${KALINDA_ECRAN:-:79}

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_regions_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_regions.adb -largs kalinda_x11.o -lX11 -pthread > /tmp/essai_regions_construction.txt 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR /tmp/essai_regions_construction.txt)"; tail -20 /tmp/essai_regions_construction.txt; exit 2; }

Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
trap 'kill $XPID 2>/dev/null' EXIT
sleep 1
export DISPLAY=$ECRAN
TRAVAIL=$(mktemp -d)
echo "$NB $OPS $PREMIERE" > "$TRAVAIL/ESSAI_REGIONS.PARAM"
( cd "$TRAVAIL" && exec timeout 1800 "$RACINE/essai_regions_x86_64_X11" < /dev/null ) > /tmp/essai_regions.txt 2>&1 & BPID=$!
while kill -0 $BPID 2>/dev/null; do
	grep -q "^BILAN\|^ECHEC  EXCEPTION" /tmp/essai_regions.txt && { sleep 1; kill $BPID 2>/dev/null; break; }
	sleep 1
done
wait $BPID 2>/dev/null; CODE=0
grep -q "^ECHEC  EXCEPTION" /tmp/essai_regions.txt && CODE=1
rm -rf "$TRAVAIL"
sed 's/DISK (I(nsert) nom > //g' /tmp/essai_regions.txt | grep -v '^$' > /tmp/essai_regions_net.txt
head -41 /tmp/essai_regions_net.txt | grep -v "^OPERATIONS\|^PLUS GRANDE\|^BILAN"                     # LES PREMIERS ECHECS
tail -3 /tmp/essai_regions_net.txt | grep "^OPERATIONS\|^PLUS GRANDE\|^BILAN\|^ECHEC"
grep -q "^BILAN 0 ECHEC" /tmp/essai_regions.txt && [ $CODE = 0 ]
