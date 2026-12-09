#!/bin/bash
#         ESSAI_MENUS.SH  BANC DE MENUS (LOT 6P), SANS BUREAU
#
#         CONSTRUIT src/essais/essai_menus.adb (LE BANC EST src/essais/banc_menus.adb) AVEC LES SOURCES DE LA CIBLE X11,
#         PUIS LE JOUE SOUS XVFB, UNE EXECUTION PAR GRAINE. LE BANC TIENT LA PLACE DU BUREAU ET UN MODELE DES MENUS, DE LA
#         BARRE ET DU MENU ALLUME ; APRES CHAQUE OPERATION IL COMPARE LE SYSTEME (LIGNES, MARQUES, GET_M_HDL, MENU_KEY, LA
#         BARRE A L'ECRAN) A SON MODELE. A LA CINQUIEME SCENE, IL ECRIT DES LIGNES "SONDE N X Y L H MIN MAX" PUIS
#         "ACTION N X0 Y0 X1 Y1 ... [SECOURS XS YS]" : CE SCRIPT ENFONCE LE BOUTON DE LA SOURIS EN (X0, Y0), MENE LE POINTEUR
#         AUX POINTS SUIVANTS, PREND UNE CAPTURE DE L'ECRAN (LE MENU EST DEROULE), Y MESURE LA PART DE NOIR DE CHAQUE SONDE,
#         PUIS RELACHE. AVEC SECOURS, IL PASSE QUATRE SECONDES PLUS TARD LE POINTEUR SUR UN TITRE : UN MENU_SELECT QUI NE
#         REVIENT PAS AU RELACHER REVIENT ALORS. LES GRAINES PAIRES JOUENT UNE PARTIE DE LA SCENE AU HASARD EN ZONE SERREE.
#
#         USAGE       scripts/essai_menus.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [SCENE]    (PAR DEFAUT 10, 300, 1 ;
#                     SCENE : UNE SEULE SCENE, 0 POUR TOUTES)
#         PAQUETS     xvfb xdotool xz-utils imagemagick ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)
#         ENVIRONNEMENT KALINDA_ECRAN (ECRAN XVFB, :70), KALINDA_SORTIE (SORTIE, /tmp/essai_menus.txt ; LE COMPTE RENDU DE
#                     CONSTRUCTION EN EST TIRE), KALINDA_GARDE (REPERTOIRE OU GARDER LES CAPTURES DE LA SCENE 5),
#                     KALINDA_TEMPS (SECONDES AU PLUS PAR GRAINE, 300)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
NB=${1:-10}; OPS=${2:-300}; PREMIERE=${3:-1}; SEULE=${4:-0}
ECRAN=${KALINDA_ECRAN:-:70}
SORTIE=${KALINDA_SORTIE:-/tmp/essai_menus.txt}
GARDE=${KALINDA_GARDE:-}
TEMPS=${KALINDA_TEMPS:-300}

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_menus_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_menus.adb -bargs -shared -largs kalinda_x11.o -lX11 -ldl -pthread \
	> "${SORTIE%.txt}_construction.txt" 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR ${SORTIE%.txt}_construction.txt)"; grep -a "error\|banc_menus" "${SORTIE%.txt}_construction.txt" | head -30; exit 2; }

Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
TRAVAIL=$(mktemp -d)
trap 'kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
export DISPLAY=$ECRAN
for (( I = 0; I < 50; I++ )); do xdotool getmouselocation >/dev/null 2>&1 && break; sleep 0.1; done
: > "$SORTIE"
[ -n "$GARDE" ] && mkdir -p "$GARDE"

range() { xdotool mousemove --window "$WIN" 1020 760; }        #| LE POINTEUR HORS DE CE QUE LE BANC LIT A L'ECRAN

action() {                                                      #| action N X0 Y0 X1 Y1 ... [SECOURS XS YS]
	local N=$1; shift
	local SX="" SY="" P=()
	while [ $# -gt 0 ]; do
		if [ "$1" = SECOURS ]; then SX=$2; SY=$3; break; fi
		P+=("$1"); shift
	done
	xdotool mousemove --window "$WIN" "${P[0]}" "${P[1]}"; sleep 0.3
	xdotool mousedown 1; sleep 0.4
	for (( K = 2; K < ${#P[@]}; K += 2 )); do
		xdotool mousemove --window "$WIN" "${P[$K]}" "${P[$((K+1))]}"; sleep 0.4
	done
	import -window "$WIN" "$TRAVAIL/capture.png" 2>/dev/null         #| LE MENU DEROULE
	xdotool mouseup 1
	[ -n "$GARDE" ] && cp "$TRAVAIL/capture.png" "$GARDE/$(printf 'graine%s_action%02d.png' "$G" "$N")"
	grep -ao "SONDE $N .*" "$TRAVAIL/brut.txt" | while read -r _ _ X Y L H MINI MAXI; do
		NOIR=$(convert "$TRAVAIL/capture.png" -crop "${L}x${H}+${X}+${Y}" +repage -threshold 50% -format '%[fx:int(100*(1-mean)+0.5)]' info: 2>/dev/null)
		if [ -z "$NOIR" ] || [ "$NOIR" -lt "$MINI" ] || [ "$NOIR" -gt "$MAXI" ]; then
			echo "  ECHEC ACTION $N, MENU DEROULE : LE RECTANGLE ($X,$Y) DE ${L} x ${H} A ${NOIR:-?} CENTIEMES DE NOIR, ATTENDU DE $MINI A $MAXI" >> "$TRAVAIL/sondes.txt"
		fi
	done
	if [ -n "$SX" ]; then                                         #| LE SECOURS : LE POINTEUR SUR UN TITRE, BOUTON LEVE
		sleep 4; xdotool mousemove --window "$WIN" "$SX" "$SY"; sleep 0.5
	else
		sleep 0.3
	fi
	range
}

ECHECS=0
for (( G = PREMIERE; G < PREMIERE + NB; G++ )); do
	xz -dc "$RACINE/FA.xz" > "$TRAVAIL/FA"
	echo "$G $OPS $SEULE" > "$TRAVAIL/ESSAI_MENUS.PARAM"
	: > "$TRAVAIL/brut.txt"; : > "$TRAVAIL/sondes.txt"
	( cd "$TRAVAIL" && printf 'I FA\n' | timeout "$TEMPS" "$RACINE/essai_menus_x86_64_X11" > "$TRAVAIL/brut.txt" 2>&1 ) &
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
				action $N "$@"
			fi
			N=$(( N + 1 ))
		else
			sleep 0.1
		fi
	done
	wait $PID
	tr -d '\0' < "$TRAVAIL/brut.txt" | sed 's/DISK (I(nsert) nom > //g' | grep -av '^$\|^MOUNT \|^SYNC_FLUSH \|^ACTION \|^SONDE ' > "$TRAVAIL/graine.txt"
	{ echo "=== GRAINE $G"; cat "$TRAVAIL/graine.txt"; cat "$TRAVAIL/sondes.txt"; } >> "$SORTIE"
	if ! grep -aq "^BILAN 0 ECHEC" "$TRAVAIL/graine.txt" || [ -s "$TRAVAIL/sondes.txt" ]; then
		ECHECS=$(( ECHECS + 1 ))
		echo "=== GRAINE $G"
		grep -av "^BILAN 0" "$TRAVAIL/graine.txt" | head -70
		cat "$TRAVAIL/sondes.txt"
		grep -aq "^BILAN" "$TRAVAIL/graine.txt" || echo "  PAS DE BILAN (ARRET, BOUCLE SANS FIN OU EXCEPTION NON RATTRAPEE)"
	fi
done
echo "BILAN $ECHECS ECHEC(S) SUR $NB GRAINE(S) DE $OPS OPERATIONS (SORTIE $SORTIE)"
[ $ECHECS = 0 ]
