#!/bin/bash
#         ESSAI_RESSOURCES.SH  BANC DE RESOURCES (LOT 6J), SANS BUREAU
#
#         CONSTRUIT src/essais/essai_ressources.adb AVEC LES SOURCES DE LA CIBLE X11 (ADA 83, COMME LE SYSTEME), PUIS LE JOUE
#         SOUS XVFB, UNE EXECUTION PAR GRAINE, CHACUNE SUR UNE COPIE NEUVE DU VOLUME FA.xz. APRES CHAQUE GRAINE, L'IMAGE DU
#         VOLUME EST PASSEE A scripts/verifie_volume.py (LE VOLUME) ET A scripts/verifie_ressources.py (LES FICHIERS DE
#         RESSOURCES, LUS SANS KALINDA, COMPARES A CE QUE LE BANC DIT Y AVOIR LAISSE). UNE GRAINE ECHOUE SI LE BANC COMPTE
#         UN ECHEC, S'IL NE REND PAS SON BILAN, OU SI L'UN DES DEUX VERIFICATEURS TROUVE UN DEFAUT.
#
#         USAGE       scripts/essai_ressources.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [TRACE]  (PAR DEFAUT 20, 600, 1, 0)
#                     TRACE = 1 : CHAQUE OPERATION EST ECRITE (POUR REJOUER UNE GRAINE : essai_ressources.sh 1 N GRAINE 1)
#                     UNE GRAINE MULTIPLE DE 4 TRAVAILLE DANS UNE PETITE ZONE, UNE MULTIPLE DE 5 SUR UN VOLUME PRESQUE PLEIN
#         PAQUETS     xvfb xz-utils python3 ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)
#         ENVIRONNEMENT KALINDA_ECRAN (ECRAN XVFB, :76), KALINDA_SORTIE (SORTIE, /tmp/essai_ressources.txt ; LE COMPTE RENDU
#                     DE CONSTRUCTION EN EST TIRE), KALINDA_GARDE (REPERTOIRE OU GARDER L'IMAGE DES GRAINES EN ECHEC)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
NB=${1:-20}; OPS=${2:-600}; PREMIERE=${3:-1}; TRACE=${4:-0}
ECRAN=${KALINDA_ECRAN:-:76}
SORTIE=${KALINDA_SORTIE:-/tmp/essai_ressources.txt}
GARDE=${KALINDA_GARDE:-}

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_ressources_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_ressources.adb -largs kalinda_x11.o -lX11 -pthread > "${SORTIE%.txt}_construction.txt" 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR ${SORTIE%.txt}_construction.txt)"; grep -a "error\|essai_ressources" "${SORTIE%.txt}_construction.txt" | head -30; exit 2; }

Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
TRAVAIL=$(mktemp -d)
trap 'kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
sleep 1
export DISPLAY=$ECRAN
: > "$SORTIE"
ECHECS=0
for (( G = PREMIERE; G < PREMIERE + NB; G++ )); do
	xz -dc "$RACINE/FA.xz" > "$TRAVAIL/FA"
	echo "$G $OPS $TRACE" > "$TRAVAIL/ESSAI_RESSOURCES.PARAM"
	( cd "$TRAVAIL" && printf 'I FA\n' | timeout 600 "$RACINE/essai_ressources_x86_64_X11" ) 2>&1 \
		| tr -d '\0' | sed 's/DISK (I(nsert) nom > //g' | grep -av '^$\|^MOUNT \|^SYNC_FLUSH ' > "$TRAVAIL/graine.txt"
	python3 "$RACINE/scripts/verifie_volume.py" "$TRAVAIL/FA" -c -v > "$TRAVAIL/volume.txt" 2>&1; CODE=$?
	python3 "$RACINE/scripts/verifie_ressources.py" "$TRAVAIL/FA" -v -a "$TRAVAIL/graine.txt" > "$TRAVAIL/ressources.txt" 2>&1; CODE2=$?
	{ echo "=== GRAINE $G"; grep -av "^ATTENDU \|^FICHIER \|^LACHE " "$TRAVAIL/graine.txt"; cat "$TRAVAIL/volume.txt" "$TRAVAIL/ressources.txt"; } >> "$SORTIE"
	if grep -aq "^BILAN 0 ECHEC" "$TRAVAIL/graine.txt" && [ $CODE = 0 ] && [ $CODE2 = 0 ]; then
		:
	else
		ECHECS=$(( ECHECS + 1 ))
		echo "=== GRAINE $G"
		grep -av "^OPERATIONS\|^REFUS\|^BILAN 0\|^ATTENDU \|^FICHIER \|^LACHE \|^    " "$TRAVAIL/graine.txt" | head -12
		grep -aq "^BILAN" "$TRAVAIL/graine.txt" || echo "  PAS DE BILAN (ARRET OU EXCEPTION NON RATTRAPEE)"
		[ $CODE = 0 ] || grep -a "^DEFAUT\|DEFAUT(S)\|pas un volume" "$TRAVAIL/volume.txt" | head -8
		[ $CODE2 = 0 ] || grep -a "^DEFAUT\|DEFAUT(S)" "$TRAVAIL/ressources.txt" | head -8
		[ -n "$GARDE" ] && mkdir -p "$GARDE" && cp "$TRAVAIL/FA" "$GARDE/FA_graine_$G" && cp "$TRAVAIL/graine.txt" "$GARDE/graine_$G.txt"
	fi
done
echo "BILAN $ECHECS ECHEC(S) SUR $NB GRAINE(S) DE $OPS OPERATIONS (SORTIE $SORTIE)"
[ $ECHECS = 0 ]
