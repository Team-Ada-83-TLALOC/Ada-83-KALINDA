#!/bin/bash
#         ESSAI_EVENEMENTS.SH  BANC DE EVENTS (LOT 6M), SANS BUREAU
#
#         CONSTRUIT src/essais/essai_evenements.adb (LE BANC EST src/essais/banc_evenements.adb) AVEC LES SOURCES DE LA
#         CIBLE X11, PUIS LE JOUE SOUS XVFB, UNE EXECUTION PAR GRAINE. LE BANC TIENT LA PLACE DU BUREAU ; SES SEPT PREMIERES
#         SCENES POSTENT ELLES-MEMES LEURS EVENEMENTS (LA SEPTIEME AU HASARD, CONTRE UN MODELE DE LA FILE). A LA HUITIEME,
#         LE BANC ECRIT "ACTION N" ET CE SCRIPT FAIT L'ACTION N SUR L'ECRAN XVFB PAR xdotool (TOUCHES ET BOUTON), QUE LE
#         PILOTE X11 TRADUIT EN EVENEMENTS.
#
#         USAGE       scripts/essai_evenements.sh [NB_GRAINES] [OPERATIONS] [PREMIERE]     (PAR DEFAUT 10, 2000, 1)
#         PAQUETS     xvfb xdotool xz-utils ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)
#         ENVIRONNEMENT KALINDA_ECRAN (ECRAN XVFB, :73), KALINDA_SORTIE (SORTIE, /tmp/essai_evenements.txt ; LE COMPTE
#                     RENDU DE CONSTRUCTION EN EST TIRE)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
NB=${1:-10}; OPS=${2:-2000}; PREMIERE=${3:-1}
ECRAN=${KALINDA_ECRAN:-:73}
SORTIE=${KALINDA_SORTIE:-/tmp/essai_evenements.txt}

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_evenements_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_evenements.adb -bargs -shared -largs kalinda_x11.o -lX11 -ldl -pthread \
	> "${SORTIE%.txt}_construction.txt" 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR ${SORTIE%.txt}_construction.txt)"; grep -a "error\|banc_evenements" "${SORTIE%.txt}_construction.txt" | head -30; exit 2; }

Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
TRAVAIL=$(mktemp -d)
trap 'kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
export DISPLAY=$ECRAN
for (( I = 0; I < 50; I++ )); do xdotool getmouselocation >/dev/null 2>&1 && break; sleep 0.1; done
: > "$SORTIE"

action() {                                                      #| L'ACTION N DE LA SCENE 8
	case $1 in
	1) xdotool key alt+q ;;                                       #| COMMANDE-Q (LA TOUCHE COMMANDE EST ALT)
	2) xdotool key shift+a ;;
	3) xdotool key b ;;
	4) xdotool keydown a ;;
	5) xdotool keyup a ;;
	6) xdotool mousemove --window "$WIN" 300 300; sleep 0.2; xdotool keydown alt; sleep 0.2; xdotool mousedown 1 ;;
	7) xdotool mouseup 1; sleep 0.1; xdotool keyup alt ;;
	esac
}

ECHECS=0
for (( G = PREMIERE; G < PREMIERE + NB; G++ )); do
	xz -dc "$RACINE/FA.xz" > "$TRAVAIL/FA"
	echo "$G $OPS" > "$TRAVAIL/ESSAI_EVENEMENTS.PARAM"
	: > "$TRAVAIL/brut.txt"
	( cd "$TRAVAIL" && printf 'I FA\n' | timeout 300 "$RACINE/essai_evenements_x86_64_X11" > "$TRAVAIL/brut.txt" 2>&1 ) &
	PID=$!
	WIN=""
	for (( I = 0; I < 100; I++ )); do
		sleep 0.1; WIN=$(xdotool search --name 'KALINDA - ecran' 2>/dev/null | head -1)
		[ -n "$WIN" ] && break
	done
	N=1
	while kill -0 $PID 2>/dev/null; do                            #| LES ACTIONS DEMANDEES, DANS L'ORDRE
		if [ $N -le 8 ] && grep -aq "ACTION $N\$" "$TRAVAIL/brut.txt"; then
			[ -n "$WIN" ] && timeout 5 xdotool windowfocus "$WIN" 2>/dev/null
			action $N; N=$(( N + 1 ))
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
		grep -av "^BILAN 0" "$TRAVAIL/graine.txt" | head -70
		grep -aq "^BILAN" "$TRAVAIL/graine.txt" || echo "  PAS DE BILAN (ARRET OU EXCEPTION NON RATTRAPEE)"
	fi
done
echo "BILAN $ECHECS ECHEC(S) SUR $NB GRAINE(S) DE $OPS OPERATIONS (SORTIE $SORTIE)"
[ $ECHECS = 0 ]
