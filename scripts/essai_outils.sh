#!/bin/bash
#         ESSAI_OUTILS.SH  BANC DE TOOL_UTILS (LOT 6R), SANS BUREAU
#
#         CONSTRUIT src/essais/essai_outils.adb (LE BANC EST src/essais/banc_outils.adb) AVEC LES SOURCES DE LA CIBLE X11,
#         PUIS LE JOUE SOUS XVFB, UNE EXECUTION PAR GRAINE. LE BANC TIENT LA PLACE DU BUREAU ET COMPARE CHAQUE ROUTINE DE
#         TOOL_UTILS A UN MODELE ECRIT A PART : LA VIRGULE FIXE ET LES ENTIERS LONGS CONTRE UN CALCUL SUR 64 BITS, LES
#         BITS CONTRE UN TABLEAU D'OCTETS, LES CHAINES ET MUNGER CONTRE DES CHAINES ADA, PACK_BITS CONTRE SON DECODEUR,
#         LES ANGLES CONTRE PT_TO_ANGLE, LES ICONES CONTRE LEURS BITS (DANS UN PLAN EN MEMOIRE, A L'ECRAN, EN ZONE
#         SERREE), SHIELD_CURSOR CONTRE L'ECRAN. A LA NEUVIEME SCENE, IL ECRIT DES LIGNES "ACTION N M X Y" : CE SCRIPT
#         AMENE LE POINTEUR EN X, Y. NEUF SCENES.
#
#         USAGE       scripts/essai_outils.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [SCENE]    (PAR DEFAUT 10, 300, 1 ;
#                     SCENE : UNE SEULE SCENE, 0 POUR TOUTES, -N POUR TOUTES SAUF LA SCENE N)
#         PAQUETS     xvfb xdotool xz-utils ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)
#         ENVIRONNEMENT KALINDA_ECRAN (ECRAN XVFB, :72), KALINDA_SORTIE (SORTIE, /tmp/essai_outils.txt ; LE COMPTE RENDU
#                     DE CONSTRUCTION EN EST TIRE), KALINDA_TEMPS (SECONDES AU PLUS PAR GRAINE, 300)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
NB=${1:-10}; OPS=${2:-300}; PREMIERE=${3:-1}; SEULE=${4:-0}
ECRAN=${KALINDA_ECRAN:-:72}
SORTIE=${KALINDA_SORTIE:-/tmp/essai_outils.txt}
TEMPS=${KALINDA_TEMPS:-300}

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_outils_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_outils.adb -bargs -shared -largs kalinda_x11.o -lX11 -ldl -pthread \
	> "${SORTIE%.txt}_construction.txt" 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR ${SORTIE%.txt}_construction.txt)"; grep -a "error\|banc_outils" "${SORTIE%.txt}_construction.txt" | head -30; exit 2; }

Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
TRAVAIL=$(mktemp -d)
trap 'kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
export DISPLAY=$ECRAN
for (( I = 0; I < 50; I++ )); do xdotool getmouselocation >/dev/null 2>&1 && break; sleep 0.1; done
: > "$SORTIE"

range() { xdotool mousemove --window "$WIN" 1020 760; }        #| LE POINTEUR HORS DE CE QUE LE BANC LIT A L'ECRAN

action() {                                                      #| action PAS PAS ... : "M X Y", LE POINTEUR AMENE EN X, Y
	while [ $# -gt 0 ]; do
		case "$1" in
		M)	xdotool mousemove --window "$WIN" "$2" "$3"; sleep 0.2; shift 3 ;;
		*)	shift ;;
		esac
	done
}

ECHECS=0
for (( G = PREMIERE; G < PREMIERE + NB; G++ )); do
	xz -dc "$RACINE/FA.xz" > "$TRAVAIL/FA"
	echo "$G $OPS $SEULE" > "$TRAVAIL/ESSAI_OUTILS.PARAM"
	: > "$TRAVAIL/brut.txt"
	( cd "$TRAVAIL" && printf 'I FA\n' | timeout "$TEMPS" "$RACINE/essai_outils_x86_64_X11" > "$TRAVAIL/brut.txt" 2>&1 ) &
	PID=$!
	WIN=""
	for (( I = 0; I < 100; I++ )); do
		sleep 0.1; WIN=$(xdotool search --name 'KALINDA - ecran' 2>/dev/null | head -1)
		[ -n "$WIN" ] && break
	done
	[ -n "$WIN" ] && range
	N=1
	while kill -0 $PID 2>/dev/null; do                            #| LES ACTIONS DEMANDEES, DANS L'ORDRE
		LIGNE=$(grep -ao "ACTION $N .*" "$TRAVAIL/brut.txt" | head -1)
		if [ -n "$LIGNE" ] && [ -n "$WIN" ]; then
			set -- $LIGNE; shift 2
			if [ "$1" != FIN ]; then
				timeout 5 xdotool windowfocus "$WIN" 2>/dev/null
				action "$@"
			fi
			N=$(( N + 1 ))
		else
			sleep 0.1
		fi
	done
	wait $PID
	tr -d '\0' < "$TRAVAIL/brut.txt" | sed 's/DISK (I(nsert) nom > //g' | grep -av '^$\|^MOUNT \|^SYNC_FLUSH \|^ACTION ' > "$TRAVAIL/graine.txt"
	{ echo "=== GRAINE $G"; cat "$TRAVAIL/graine.txt"; } >> "$SORTIE"
	if ! grep -aq "^BILAN 0 ECHEC" "$TRAVAIL/graine.txt"; then
		ECHECS=$(( ECHECS + 1 ))
		echo "=== GRAINE $G"
		grep -av "^BILAN 0" "$TRAVAIL/graine.txt" | head -420
		grep -aq "^BILAN" "$TRAVAIL/graine.txt" || echo "  PAS DE BILAN (ARRET, BOUCLE SANS FIN OU EXCEPTION NON RATTRAPEE)"
	fi
done
echo "BILAN $ECHECS ECHEC(S) SUR $NB GRAINE(S) DE $OPS OPERATIONS (SORTIE $SORTIE)"
[ $ECHECS = 0 ]
