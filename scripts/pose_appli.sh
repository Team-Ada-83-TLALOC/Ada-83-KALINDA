#!/bin/bash
#         POSE_APPLI.SH     POSE D'UNE APPLICATION SUR UN VOLUME KALINDA (DEMONSTRATEUR 4)
#
#         CREE A LA RACINE DU VOLUME UN FICHIER DE TYPE APPL DONT LA PARTIE DONNEES DONNE LE CHEMIN, SUR L'HOTE,
#         DE LA BIBLIOTHEQUE DE L'APPLICATION (make_appli_x86_64_X11.sh). LE BUREAU LA LANCE PAR UN DOUBLE-CLIC.
#
#         USAGE       scripts/pose_appli.sh VOLUME NOM BIBLIOTHEQUE [CREATEUR [TAILLE_KO [ICONE.pbm [TYPE ICONE.pbm]...]]]
#                     ex. scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR 256
#                     scripts/pose_appli.sh --document VOLUME NOM TYPE CREATEUR TEXTE    (OU scripts/pose_document.sh)
#                     ex. scripts/pose_document.sh FA Lettre TEXT BJOR "Bonjour de la lettre"
#         LA TAILLE (384 KO PAR DEFAUT) VA DANS LA RESSOURCE DE TAILLE DE L'APPLICATION (LOT 4B).
#         ICONES      (LOT 4C) ICONE.pbm EST CELLE DE L'APPLICATION ; CHAQUE COUPLE TYPE ICONE.pbm DONNE CELLE DE SES
#                     DOCUMENTS DE CE TYPE. PBM 32 x 32 (P1 OU P4) ; LE MASQUE EST LA SILHOUETTE PLEINE (icone_pbm.py).
#                     ex. scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR 256 \
#                           src/appli/bonjour.pbm TEXT src/appli/bonjour_texte.pbm
#         DOSSIER     (LOT 5C) KALINDA_DOSSIER=Accessoires POSE LE FICHIER DANS CE DOSSIER DE LA RACINE (CREE S'IL
#                     MANQUE) ; LES APPLICATIONS DU DOSSIER Accessoires SONT LES ACCESSOIRES DU MENU PLUME.
#         ECRAN       Xvfb S'IL EST INSTALLE (SUR UN NUMERO D'ECRAN LIBRE), SINON L'ECRAN DE LA SESSION ($DISPLAY) :
#                     UNE FENETRE KALINDA S'Y OUVRE LE TEMPS DE LA POSE. KALINDA_ECRAN=:N IMPOSE UN ECRAN.
#         PREALABLE   LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
SUFFIXE=${KALINDA_DOSSIER:+:$KALINDA_DOSSIER}						#| APPL:DOSSIER (LOT 5C)
if [ "${1:-}" = "--document" ]; then
	shift
	VOLUME=$(readlink -f "${1:?VOLUME}"); NOM=${2:?NOM}; TYPE_DOC=${3:?TYPE}; CREATEUR=${4:?CREATEUR}; TEXTE=${5:-}
	LIGNES=$(printf 'DOCU%s\n%s\n%s\n%s\n%s' "$SUFFIXE" "$NOM" "$TYPE_DOC" "$CREATEUR" "$TEXTE")
else
	VOLUME=$(readlink -f "${1:?VOLUME}"); NOM=${2:?NOM}; BIBLIOTHEQUE=$(readlink -f "${3:?BIBLIOTHEQUE}")
	CREATEUR=${4:-????}; TAILLE=${5:-384}
	LIGNES=$(printf 'APPL%s\n%s\n%s\n%s\n%s' "$SUFFIXE" "$NOM" "$BIBLIOTHEQUE" "$CREATEUR" "$TAILLE")
	shift $(( $# < 5 ? $# : 5 ))
	ICONES=""; NB=0										#| LES ICONES : CELLE DE L'APPLICATION (TYPE APPL),
	if [ $# -gt 0 ]; then									#| PUIS UN COUPLE TYPE ICONE PAR TYPE DE DOCUMENT
		set -- APPL "$@"
		while [ $# -ge 2 ]; do
			PLANS=$(python3 "$RACINE/scripts/icone_pbm.py" "$2") || exit 2
			ICONES=$(printf '%s\n%s\n%s' "$ICONES" "$1" "$PLANS"); NB=$((NB + 1)); shift 2
		done
		[ $# -eq 0 ] || { echo "ICONE SANS TYPE OU TYPE SANS ICONE : $1"; exit 2; }
	fi
	LIGNES=$(printf '%s\n%s%s' "$LIGNES" "$NB" "$ICONES")
fi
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
( cd "$TRAVAIL" && printf 'I FA\n%s\n' "$LIGNES" | timeout 120 "$RACINE/pose_appli_x86_64_X11" ) \
	> "$TRAVAIL/pose.txt" 2>&1
sed -i 's/DISK (I(nsert) nom > //g' "$TRAVAIL/pose.txt"					#| L'INVITE DU LECTEUR PEUT PRECEDER "POSE" SUR SA LIGNE (LOT 6H)
grep -E '^(POSE|ECHEC|raised|KALINDA)' "$TRAVAIL/pose.txt"
grep -q '^POSE ' "$TRAVAIL/pose.txt"
