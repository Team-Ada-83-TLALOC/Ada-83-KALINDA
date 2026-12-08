#!/bin/bash
#         ESSAI_FENETRES.SH  BANC DE WINDOWS (LOT 6N), SANS BUREAU
#
#         CONSTRUIT src/essais/essai_fenetres.adb (LE BANC EST src/essais/banc_fenetres.adb) AVEC LES SOURCES DE LA CIBLE
#         X11, PUIS LE JOUE SOUS XVFB, UNE EXECUTION PAR GRAINE. LE BANC TIENT LA PLACE DU BUREAU ET POSSEDE TOUTES LES
#         FENETRES ; APRES CHAQUE OPERATION IL COMPARE LE SYSTEME (LISTE, ALLUMAGE, ACTIVATIONS, REGIONS VISIBLES,
#         FIND_WINDOW, ECRAN) A SON MODELE. A LA SIXIEME SCENE, IL ECRIT "ACTION N" ET CE SCRIPT FAIT L'ACTION N A LA SOURIS
#         DE L'ECRAN XVFB PAR xdotool (RETAILLE, TIRAGE, CASE DE FERMETURE).
#
#         USAGE       scripts/essai_fenetres.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [SCENE]     (PAR DEFAUT 10, 300, 1 ;
#                     SCENE : UNE SEULE SCENE, 0 POUR TOUTES)
#         PAQUETS     xvfb xdotool xz-utils ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)
#         ENVIRONNEMENT KALINDA_ECRAN (ECRAN XVFB, :72), KALINDA_SORTIE (SORTIE, /tmp/essai_fenetres.txt ; LE COMPTE
#                     RENDU DE CONSTRUCTION EN EST TIRE)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
NB=${1:-10}; OPS=${2:-300}; PREMIERE=${3:-1}; SEULE=${4:-0}
ECRAN=${KALINDA_ECRAN:-:72}
SORTIE=${KALINDA_SORTIE:-/tmp/essai_fenetres.txt}

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_fenetres_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_fenetres.adb -bargs -shared -largs kalinda_x11.o -lX11 -ldl -pthread \
	> "${SORTIE%.txt}_construction.txt" 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR ${SORTIE%.txt}_construction.txt)"; grep -a "error\|banc_fenetres" "${SORTIE%.txt}_construction.txt" | head -30; exit 2; }

Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
TRAVAIL=$(mktemp -d)
trap 'kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
export DISPLAY=$ECRAN
for (( I = 0; I < 50; I++ )); do xdotool getmouselocation >/dev/null 2>&1 && break; sleep 0.1; done
: > "$SORTIE"

action() {                                                      #| L'ACTION N DE LA SCENE 6 (COORDONNEES DE L'ECRAN KALINDA)
	case $1 in
	1) xdotool mousemove --window "$WIN" 292 212; sleep 0.3; xdotool mousedown 1; sleep 1.2       #| CASE DE RETAILLE
	   xdotool mousemove --window "$WIN" 600 500; sleep 0.6                                       #| AU-DELA DU MAXIMUM
	   xdotool mousemove --window "$WIN" 330 250; sleep 0.6; xdotool mouseup 1 ;;                 #| RAMENEE : (238,158)
	2) xdotool mousemove --window "$WIN" 480 90; sleep 0.3; xdotool mousedown 1; sleep 1.2        #| BARRE DE TITRE
	   xdotool mousemove --window "$WIN" 510 120; sleep 0.5
	   xdotool mousemove --window "$WIN" 530 140; sleep 0.6; xdotool mouseup 1 ;;                 #| (+50, +50)
	3) xdotool mousemove --window "$WIN" 463 140; sleep 0.3; xdotool mousedown 1; sleep 1.2; xdotool mouseup 1 ;;
	4) xdotool mousemove --window "$WIN" 463 140; sleep 0.3; xdotool mousedown 1; sleep 1.2
	   xdotool mousemove --window "$WIN" 600 300; sleep 0.6; xdotool mouseup 1 ;;
	5) xdotool mousemove --window "$WIN" 1020 760 ;;                                            #| LE POINTEUR HORS DES FENETRES (LE BANC LIT
	esac                                                                                          #| L'ECRAN)
}

ECHECS=0
for (( G = PREMIERE; G < PREMIERE + NB; G++ )); do
	xz -dc "$RACINE/FA.xz" > "$TRAVAIL/FA"
	echo "$G $OPS $SEULE" > "$TRAVAIL/ESSAI_FENETRES.PARAM"
	: > "$TRAVAIL/brut.txt"
	( cd "$TRAVAIL" && printf 'I FA\n' | timeout 300 "$RACINE/essai_fenetres_x86_64_X11" > "$TRAVAIL/brut.txt" 2>&1 ) &
	PID=$!
	WIN=""
	for (( I = 0; I < 100; I++ )); do
		sleep 0.1; WIN=$(xdotool search --name 'KALINDA - ecran' 2>/dev/null | head -1)
		[ -n "$WIN" ] && break
	done
	[ -n "$WIN" ] && xdotool mousemove --window "$WIN" 1020 760                                   #| LE POINTEUR HORS DES FENETRES
	N=1
	while kill -0 $PID 2>/dev/null; do                            #| LES ACTIONS DEMANDEES, DANS L'ORDRE
		if [ $N -le 5 ] && grep -aq "ACTION $N\$" "$TRAVAIL/brut.txt"; then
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
