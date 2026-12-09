#!/bin/bash
#         ESSAI_DIALOGUES.SH  BANC DE DIALOGUES (LOT 6Q), SANS BUREAU
#
#         CONSTRUIT src/essais/essai_dialogues.adb (LE BANC EST src/essais/banc_dialogues.adb) AVEC LES SOURCES DE LA CIBLE
#         X11, PUIS LE JOUE SOUS XVFB, UNE EXECUTION PAR GRAINE. LE BANC TIENT LA PLACE DU BUREAU ET UN MODELE DU DIALOGUE A
#         L'ESSAI (ITEMS, TEXTES, CHAMP DE SAISIE COURANT, PARAMETRES) ; APRES CHAQUE OPERATION IL COMPARE LE SYSTEME
#         (GET_D_ITEM, GET_I_TEXT, L'EDITEUR DU CHAMP, LE CONTENU DE LA FENETRE A L'ECRAN) A SON MODELE. A LA CINQUIEME
#         SCENE, IL ECRIT DES LIGNES "ACTION N PAS PAS ..." AVANT D'ENTRER DANS MODAL_DIALOG : CE SCRIPT JOUE LES PAS,
#         "C X Y" (UN CLIC EN X, Y) OU "K TOUCHE" (UNE TOUCHE, AU SENS DE XDOTOOL : Return, Escape, Tab, alt+period...),
#         PUIS RANGE LE POINTEUR. HUIT SCENES ; LA CINQUIEME N'EST JOUEE QU'A LA PREMIERE GRAINE. LES GRAINES PAIRES JOUENT LA
#         SCENE AU HASARD EN ZONE SERREE.
#
#         USAGE       scripts/essai_dialogues.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [SCENE] [MODE]    (PAR DEFAUT 10, 300, 1 ;
#                     SCENE : UNE SEULE SCENE, 0 POUR TOUTES ; UN CINQUIEME ARGUMENT 1 : LA SCENE AU HASARD NE CHANGE PAS LES
#                     TEXTES DE PARAM_TEXT, POUR UN RELEVE SUR UN SYSTEME D'AVANT LE LOT 6Q, QUI LES REMPLACAIT A LA CREATION)
#         PAQUETS     xvfb xdotool xz-utils ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)
#         ENVIRONNEMENT KALINDA_ECRAN (ECRAN XVFB, :71), KALINDA_SORTIE (SORTIE, /tmp/essai_dialogues.txt ; LE COMPTE RENDU
#                     DE CONSTRUCTION EN EST TIRE), KALINDA_TEMPS (SECONDES AU PLUS PAR GRAINE, 400)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
NB=${1:-10}; OPS=${2:-300}; PREMIERE=${3:-1}; SEULE=${4:-0}; MODE=${5:-0}
ECRAN=${KALINDA_ECRAN:-:71}
SORTIE=${KALINDA_SORTIE:-/tmp/essai_dialogues.txt}
TEMPS=${KALINDA_TEMPS:-400}

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_dialogues_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_dialogues.adb -bargs -shared -largs kalinda_x11.o -lX11 -ldl -pthread \
	> "${SORTIE%.txt}_construction.txt" 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR ${SORTIE%.txt}_construction.txt)"; grep -a "error\|banc_dialogues" "${SORTIE%.txt}_construction.txt" | head -30; exit 2; }

Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
TRAVAIL=$(mktemp -d)
trap 'kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
export DISPLAY=$ECRAN
for (( I = 0; I < 50; I++ )); do xdotool getmouselocation >/dev/null 2>&1 && break; sleep 0.1; done
: > "$SORTIE"

range() { xdotool mousemove --window "$WIN" 1020 760; }        #| LE POINTEUR HORS DE CE QUE LE BANC LIT A L'ECRAN

action() {                                                      #| action PAS PAS ... : "C X Y" UN CLIC, "K TOUCHE" UNE TOUCHE
	sleep 0.5                                                     #| LE BANC ENTRE DANS MODAL_DIALOG
	while [ $# -gt 0 ]; do
		case "$1" in
		C)	xdotool mousemove --window "$WIN" "$2" "$3"; sleep 0.25
			xdotool mousedown 1; sleep 0.25; xdotool mouseup 1; sleep 0.25; shift 3 ;;
		K)	xdotool key "$2"; sleep 0.3; shift 2 ;;
		*)	shift ;;
		esac
	done
	range
}

ECHECS=0
for (( G = PREMIERE; G < PREMIERE + NB; G++ )); do
	xz -dc "$RACINE/FA.xz" > "$TRAVAIL/FA"
	S=$SEULE; [ "$SEULE" = 0 ] && [ "$G" != "$PREMIERE" ] && S=-5                 #| LA SCENE 5 (TROIS MINUTES) NE DEPEND PAS DE LA GRAINE : ELLE
	echo "$G $OPS $S $MODE" > "$TRAVAIL/ESSAI_DIALOGUES.PARAM"                #| N'EST JOUEE QU'A LA PREMIERE
	: > "$TRAVAIL/brut.txt"
	( cd "$TRAVAIL" && printf 'I FA\n' | timeout "$TEMPS" "$RACINE/essai_dialogues_x86_64_X11" > "$TRAVAIL/brut.txt" 2>&1 ) &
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
		grep -av "^BILAN 0" "$TRAVAIL/graine.txt" | head -70
		grep -aq "^BILAN" "$TRAVAIL/graine.txt" || echo "  PAS DE BILAN (ARRET, BOUCLE SANS FIN OU EXCEPTION NON RATTRAPEE)"
	fi
done
echo "BILAN $ECHECS ECHEC(S) SUR $NB GRAINE(S) DE $OPS OPERATIONS (SORTIE $SORTIE)"
[ $ECHECS = 0 ]
