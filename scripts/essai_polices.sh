#!/bin/bash
#         ESSAI_POLICES.SH     BANC DE FONTS (LOT 6L), SANS BUREAU
#
#         CONSTRUIT src/essais/essai_polices.adb AVEC LES SOURCES DE LA CIBLE X11 (ADA 83, COMME LE SYSTEME), PASSE LES
#         POLICES DE LA "ROM" A scripts/verifie_polices.py (LUES DANS LE SOURCE), PUIS JOUE LE BANC SOUS XVFB, UNE EXECUTION
#         PAR GRAINE, CHACUNE SUR UNE COPIE NEUVE DU VOLUME FA.xz ; APRES CHAQUE GRAINE, L'IMAGE DU VOLUME PASSE PAR
#         scripts/verifie_volume.py ET scripts/verifie_ressources.py. LES SIX PREMIERES SCENES SONT LES MEMES A CHAQUE
#         GRAINE ; LA SEPTIEME EST TIREE AU HASARD.
#
#         USAGE       scripts/essai_polices.sh [NB_GRAINES] [OPERATIONS] [PREMIERE]     (PAR DEFAUT 10, 400, 1)
#         PAQUETS     xvfb xz-utils python3 ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)
#         ENVIRONNEMENT KALINDA_ECRAN (ECRAN XVFB, :74), KALINDA_SORTIE (SORTIE, /tmp/essai_polices.txt ; LE COMPTE RENDU
#                     DE CONSTRUCTION EN EST TIRE)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
NB=${1:-10}; OPS=${2:-400}; PREMIERE=${3:-1}
ECRAN=${KALINDA_ECRAN:-:74}
SORTIE=${KALINDA_SORTIE:-/tmp/essai_polices.txt}

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_polices_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_polices.adb -largs kalinda_x11.o -lX11 -pthread > "${SORTIE%.txt}_construction.txt" 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR ${SORTIE%.txt}_construction.txt)"; grep -a "error\|essai_polices" "${SORTIE%.txt}_construction.txt" | head -30; exit 2; }

: > "$SORTIE"
python3 "$RACINE/scripts/verifie_polices.py" "$RACINE/src/impl_sys/kalinda-resources-impl.adb" > "${SORTIE%.txt}_rom.txt" 2>&1; CODE0=$?
cat "${SORTIE%.txt}_rom.txt" >> "$SORTIE"
grep -a "^POLICES\|DEFAUT" "${SORTIE%.txt}_rom.txt" | head -12

Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
TRAVAIL=$(mktemp -d)
trap 'kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
sleep 1
export DISPLAY=$ECRAN
ECHECS=0
for (( G = PREMIERE; G < PREMIERE + NB; G++ )); do
	xz -dc "$RACINE/FA.xz" > "$TRAVAIL/FA"
	echo "$G $OPS" > "$TRAVAIL/ESSAI_POLICES.PARAM"
	( cd "$TRAVAIL" && printf 'I FA\n' | timeout 600 "$RACINE/essai_polices_x86_64_X11" ) 2>&1 \
		| tr -d '\0' | sed 's/DISK (I(nsert) nom > //g' | grep -av '^$\|^MOUNT \|^SYNC_FLUSH ' > "$TRAVAIL/graine.txt"
	python3 "$RACINE/scripts/verifie_volume.py" "$TRAVAIL/FA" -c -v > "$TRAVAIL/volume.txt" 2>&1; CODE=$?
	python3 "$RACINE/scripts/verifie_ressources.py" "$TRAVAIL/FA" -v > "$TRAVAIL/ressources.txt" 2>&1; CODE2=$?
	{ echo "=== GRAINE $G"; cat "$TRAVAIL/graine.txt" "$TRAVAIL/volume.txt" "$TRAVAIL/ressources.txt"; } >> "$SORTIE"
	if grep -aq "^BILAN 0 ECHEC" "$TRAVAIL/graine.txt" && [ $CODE = 0 ] && [ $CODE2 = 0 ]; then
		:
	else
		ECHECS=$(( ECHECS + 1 ))
		echo "=== GRAINE $G"
		grep -av "^BILAN 0" "$TRAVAIL/graine.txt" | head -60
		grep -aq "^BILAN" "$TRAVAIL/graine.txt" || echo "  PAS DE BILAN (ARRET OU EXCEPTION NON RATTRAPEE)"
		[ $CODE = 0 ] || grep -a "^DEFAUT\|DEFAUT(S)\|pas un volume" "$TRAVAIL/volume.txt" | head -8
		[ $CODE2 = 0 ] || grep -a "^DEFAUT\|DEFAUT(S)" "$TRAVAIL/ressources.txt" | head -8
	fi
done
[ $CODE0 = 0 ] || ECHECS=$(( ECHECS + 1 ))
echo "BILAN $ECHECS ECHEC(S) SUR $NB GRAINE(S) DE $OPS OPERATIONS, ET LES POLICES DE LA ROM (SORTIE $SORTIE)"
[ $ECHECS = 0 ]
