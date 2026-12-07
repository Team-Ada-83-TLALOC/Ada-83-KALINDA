#!/bin/bash
#         ESSAI_CATALOGUE.SH  ESSAI DU CATALOGUE (B-ARBRE) ET DE LA DESTRUCTION, SANS FINDER
#
#         CONSTRUIT src/essais/essai_catalogue.adb AVEC LES SOURCES DE LA CIBLE X11, PUIS LE JOUE EN DEUX SESSIONS
#         SUR UNE MEME COPIE DU VOLUME FA.xz (LA SECONDE RELIT CE QUE LA PREMIERE A LAISSE).
#         CHAQUE CONTROLE ECRIT "OK" OU "ECHEC" ; LE SCRIPT REND 0 SI AUCUN ECHEC.
#
#         USAGE       scripts/essai_catalogue.sh
#         SORTIE      essais/AAAAMMJJ_HHMMSS_catalogue/  (session1.txt, session2.txt, resume.txt)
#         PAQUETS     xvfb xz-utils ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
SORTIE=$RACINE/essais/$(date +%Y%m%d_%H%M%S)_catalogue
TRAVAIL=$(mktemp -d)
ECRAN=${KALINDA_ECRAN:-:78}
mkdir -p "$SORTIE"

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_catalogue_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_catalogue.adb -largs kalinda_x11.o -lX11 -pthread > "$SORTIE/construction.txt" 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR $SORTIE/construction.txt)"; exit 2; }

xz -dc "$RACINE/FA.xz" > "$TRAVAIL/FA"
Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
trap 'kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
sleep 1
export DISPLAY=$ECRAN

for S in 1 2; do
	[ $S = 1 ] && SESSION=PREMIERE || SESSION=SECONDE
	( cd "$TRAVAIL" && printf 'I FA\n%s\n' $SESSION | timeout 300 "$RACINE/essai_catalogue_x86_64_X11" ) > "$SORTIE/session$S.txt" 2>&1
	echo "SESSION $S ($SESSION) : CODE $?" >> "$SORTIE/resume.txt"
	sed -i 's/DISK (I(nsert) nom > //g' "$SORTIE/session$S.txt"                       # L'INVITE DU LECTEUR PEUT PRECEDER UN "OK" SUR SA LIGNE
done

grep -h "^ECHEC\|^BILAN\|raised" "$SORTIE"/session*.txt >> "$SORTIE/resume.txt"
for S in 1 2; do
	echo "SESSION $S : $(grep -c '^OK' "$SORTIE/session$S.txt") CONTROLE(S) REUSSI(S)" >> "$SORTIE/resume.txt"
done
cat "$SORTIE/resume.txt"; echo "SORTIE       $SORTIE"
! grep -q "^ECHEC\|raised" "$SORTIE"/session*.txt && grep -q "^BILAN 0" "$SORTIE/session2.txt"
