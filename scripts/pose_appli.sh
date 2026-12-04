#!/bin/bash
#         POSE_APPLI.SH     POSE D'UNE APPLICATION SUR UN VOLUME KALINDA (DEMONSTRATEUR 4)
#
#         CREE A LA RACINE DU VOLUME UN FICHIER DE TYPE APPL DONT LA PARTIE DONNEES DONNE LE CHEMIN, SUR L'HOTE,
#         DE LA BIBLIOTHEQUE DE L'APPLICATION (make_appli_x86_64_X11.sh). LE BUREAU LA LANCE PAR UN DOUBLE-CLIC.
#
#         USAGE       scripts/pose_appli.sh VOLUME NOM BIBLIOTHEQUE [CREATEUR]
#                     ex. scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR
#         ECRAN       Xvfb S'IL EST INSTALLE (SUR UN NUMERO D'ECRAN LIBRE), SINON L'ECRAN DE LA SESSION ($DISPLAY) :
#                     UNE FENETRE KALINDA S'Y OUVRE LE TEMPS DE LA POSE. KALINDA_ECRAN=:N IMPOSE UN ECRAN.
#         PREALABLE   LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
VOLUME=$(readlink -f "${1:?VOLUME}"); NOM=${2:?NOM}; BIBLIOTHEQUE=$(readlink -f "${3:?BIBLIOTHEQUE}"); CREATEUR=${4:-????}
TRAVAIL=$(mktemp -d)

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -q -a -D ../build_x86_64_X11 -o ../pose_appli_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/pose_appli.adb -largs kalinda_x11.o -lX11 -pthread > "$TRAVAIL/construction.txt" 2>&1 \
	|| { cat "$TRAVAIL/construction.txt"; exit 2; }

XPID=
trap '[ -n "$XPID" ] && kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
if [ -n "${KALINDA_ECRAN:-}" ]; then
	export DISPLAY=$KALINDA_ECRAN
elif command -v Xvfb >/dev/null 2>&1; then
	N=79
	while [ -e /tmp/.X11-unix/X$N ] || [ -e /tmp/.X$N-lock ]; do N=$((N + 1)); done
	Xvfb :$N -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
	for I in $(seq 1 50); do [ -e /tmp/.X11-unix/X$N ] && break; sleep 0.1; done
	if [ -e /tmp/.X11-unix/X$N ]; then
		export DISPLAY=:$N
	else
		kill $XPID 2>/dev/null; XPID=
		echo "Xvfb N'A PAS DEMARRE SUR :$N, ESSAI SUR L'ECRAN DE LA SESSION"
	fi
fi
[ -n "${DISPLAY:-}" ] || { echo "PAS D'ECRAN : INSTALLER xvfb, OU LANCER DEPUIS LA SESSION GRAPHIQUE"; exit 2; }
ln -s "$VOLUME" "$TRAVAIL/FA"
( cd "$TRAVAIL" && printf 'I FA\n%s\n%s\n%s\n' "$NOM" "$BIBLIOTHEQUE" "$CREATEUR" | timeout 120 "$RACINE/pose_appli_x86_64_X11" ) \
	> "$TRAVAIL/pose.txt" 2>&1
grep -E '^(POSE|ECHEC|raised|KALINDA)' "$TRAVAIL/pose.txt"
grep -q '^POSE ' "$TRAVAIL/pose.txt"
