#!/bin/bash
#         ESSAI_TEXTE.SH  BANC DE TEXT_EDIT (LOT 6G), SANS BUREAU
#
#         CONSTRUIT src/essais/essai_texte.adb AVEC LES SOURCES DE LA CIBLE X11 (ADA 83, COMME LE SYSTEME), PUIS LE
#         JOUE SOUS XVFB SUR LES GRAINES PREMIERE .. PREMIERE + NB_GRAINES - 1. LES PARAMETRES PASSENT PAR LE FICHIER
#         ESSAI_TEXTE.PARAM (L'ENTREE STANDARD EST CELLE DU LECTEUR DE DISQUETTES). LE PROGRAMME EST ARRETE APRES SON
#         BILAN : LA TACHE X11_INPUT.LISTEN NE S'ARRETE QU'APRES UNE PREMIERE ENTREE. CODE DE SORTIE 0 SI AUCUN ECHEC.
#
#         USAGE       scripts/essai_texte.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] (PAR DEFAUT 10, 600, 1)
#         PAQUETS     xvfb ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)
#         ENVIRONNEMENT KALINDA_ECRAN (ECRAN XVFB, :78), KALINDA_SORTIE (SORTIE, /tmp/essai_texte.txt ; LE FICHIER NET ET LE
#                     COMPTE RENDU DE CONSTRUCTION EN SONT TIRES)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
NB=${1:-10}; OPS=${2:-600}; PREMIERE=${3:-1}
ECRAN=${KALINDA_ECRAN:-:78}
SORTIE=${KALINDA_SORTIE:-/tmp/essai_texte.txt}; NET=${SORTIE%.txt}_net.txt

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_texte_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_texte.adb -largs kalinda_x11.o -lX11 -pthread > "${SORTIE%.txt}_construction.txt" 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR "${SORTIE%.txt}_construction.txt")"; tail -20 "${SORTIE%.txt}_construction.txt"; exit 2; }

Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
trap 'kill $XPID 2>/dev/null' EXIT
sleep 1
export DISPLAY=$ECRAN
TRAVAIL=$(mktemp -d)
echo "$NB $OPS $PREMIERE" > "$TRAVAIL/ESSAI_TEXTE.PARAM"
( cd "$TRAVAIL" && exec timeout 1800 "$RACINE/essai_texte_x86_64_X11" < /dev/null ) > "$SORTIE" 2>&1 & BPID=$!
while kill -0 $BPID 2>/dev/null; do
	grep -aq "^BILAN\|^ECHEC  EXCEPTION" "$SORTIE" && { sleep 1; kill $BPID 2>/dev/null; break; }
	sleep 1
done
wait $BPID 2>/dev/null; CODE=0
grep -aq "^ECHEC  EXCEPTION" "$SORTIE" && CODE=1
rm -rf "$TRAVAIL"
tr -d '\0' < "$SORTIE" | sed 's/DISK (I(nsert) nom > //g' | grep -v '^$' > "$NET"
head -60 "$NET" | grep -av "^OPERATIONS\|^PIXELS RELUS\|^BILAN"                     # LES PREMIERS ECHECS
tail -3 "$NET" | grep -a "^OPERATIONS\|^PIXELS RELUS\|^BILAN\|^ECHEC"
grep -aq "^BILAN 0 ECHEC" "$SORTIE" && [ $CODE = 0 ]
