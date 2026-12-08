#!/bin/bash
#         ESSAI_CHARGEUR.SH    BANC DE SEGMENT_LOADER (LOT 6K), SANS BUREAU
#
#         CONSTRUIT src/essais/essai_chargeur.adb AVEC LES SOURCES DE LA CIBLE X11 (ADA 83, COMME LE SYSTEME) ET LES NEUF
#         APPLICATIONS D'ESSAI (src/essais/eprouvette_a.adb .. eprouvette_i.adb, COMME make_appli_x86_64_X11.sh), LES POSE
#         SUR UNE COPIE DU VOLUME FA.xz (scripts/pose_appli.sh), PUIS JOUE LE BANC SOUS XVFB, UNE EXECUTION PAR SCENE,
#         CHACUNE SUR UNE COPIE NEUVE DE CE VOLUME ET DANS UN TEMPS LIMITE (UN PROGRAMME QUI GARDE LE JETON ARRETE TOUT).
#         APRES CHAQUE SCENE, L'IMAGE DU VOLUME EST PASSEE A scripts/verifie_volume.py ET A scripts/verifie_ressources.py.
#         UNE SCENE ECHOUE SI LE BANC COMPTE UN ECHEC, S'IL NE REND PAS SON BILAN, OU SI UN VERIFICATEUR TROUVE UN DEFAUT.
#
#         USAGE       scripts/essai_chargeur.sh [SCENES]             (PAR DEFAUT TOUTES ; ex. "2 3 12")
#         PAQUETS     xvfb xz-utils python3 ; LA CIBLE X11 DOIT AVOIR ETE CONSTRUITE (kalinda_x11.o)
#         ENVIRONNEMENT KALINDA_ECRAN (ECRAN XVFB, :75), KALINDA_SORTIE (SORTIE, /tmp/essai_chargeur.txt ; LE COMPTE RENDU
#                     DE CONSTRUCTION EN EST TIRE), KALINDA_GARDE (REPERTOIRE OU GARDER L'IMAGE DES SCENES EN ECHEC),
#                     KALINDA_TEMPS (SECONDES ACCORDEES A UNE SCENE, 120), KALINDA_MODELE (IMAGE DU VOLUME AVEC LES
#                     APPLICATIONS POSEES : REPRISE SI ELLE EXISTE, GARDEE LA SINON ; ELLE DONNE LES CHEMINS DES
#                     BIBLIOTHEQUES, ELLE NE SERT DONC QU'A LA COPIE DE KALINDA QUI L'A FAITE)

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
NB_SCENES=20
SCENES=${1:-$(seq -s ' ' 1 $NB_SCENES)}
ECRAN=${KALINDA_ECRAN:-:75}
SORTIE=${KALINDA_SORTIE:-/tmp/essai_chargeur.txt}
GARDE=${KALINDA_GARDE:-}
TEMPS=${KALINDA_TEMPS:-120}
CONSTRUCTION="${SORTIE%.txt}_construction.txt"

cd "$RACINE/build_x86_64_X11" || { echo "CONSTRUIRE D'ABORD LA CIBLE X11 (make_x86_64_linux_X11.sh)"; exit 2; }
SRCS="-aI../src -aI../src/api -aI../src/api_bdy -aI../src/finder -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux -aI../src/x86_64_X11 -aI../src/essais"
gnatmake -a -D ../build_x86_64_X11 -o ../essai_chargeur_x86_64_X11 -g -gnat83 $SRCS -aO../build_x86_64_X11 \
	../src/essais/essai_chargeur.adb -bargs -shared -largs kalinda_x11.o -lX11 -ldl -pthread > "$CONSTRUCTION" 2>&1 \
	|| { echo "CONSTRUCTION EN ECHEC (VOIR $CONSTRUCTION)"; grep -a "error\|essai_chargeur" "$CONSTRUCTION" | head -30; exit 2; }

for L in a b c d e f g h i; do										#| LES EPROUVETTES : UNE BIBLIOTHEQUE PAR APPLICATION
	OBJ=$RACINE/build_appli_x86_64_X11/eprouvette_$L
	mkdir -p "$OBJ" "$RACINE/appli_x86_64_X11"
	( cd "$OBJ" && S="-I$RACINE/src/essais -I$RACINE/src/impl_appl -I$RACINE/src/api -I$RACINE/src/api_bdy" \
	  && gnatmake -q -c -a -gnat83 -g -fPIC $S -D "$OBJ" "$RACINE/src/essais/eprouvette_$L.adb" \
	  && gnatbind -n -Leprouvette_$L -shared -I- $S -aO"$OBJ" eprouvette_$L.ali \
	  && gcc -c -fPIC -g b~eprouvette_$L.adb \
	  && gcc -shared -Wl,-Bsymbolic -o "$RACINE/appli_x86_64_X11/libeprouvette_$L.so" *.o -lgnat ) >> "$CONSTRUCTION" 2>&1 \
	  || { echo "CONSTRUCTION DE eprouvette_$L EN ECHEC (VOIR $CONSTRUCTION)"; grep -a "error" "$CONSTRUCTION" | head -30; exit 2; }
done

TRAVAIL=$(mktemp -d)
XPID=
trap '[ -n "$XPID" ] && kill $XPID 2>/dev/null; rm -rf "$TRAVAIL"' EXIT
cd "$RACINE"
Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 & XPID=$!
sleep 1
export DISPLAY=$ECRAN
export KALINDA_ECRAN=$ECRAN										#| pose_appli.sh SE SERT DU MEME ECRAN
MODELE=$TRAVAIL/MODELE
if [ -n "${KALINDA_MODELE:-}" ] && [ -s "$KALINDA_MODELE" ]; then
	cp "$KALINDA_MODELE" "$MODELE"
else
xz -dc "$RACINE/FA.xz" > "$MODELE"
python3 "$RACINE/archives/repare_volume_lot0.py" "$MODELE" > /dev/null 2>&1
BIB=$RACINE/appli_x86_64_X11
(	for L in a b c d e f g h i; do
		scripts/pose_appli.sh "$MODELE" "Eprouvette $(echo $L | tr a-z A-Z)" "$BIB/libeprouvette_$L.so" EPRV 256 || exit 2
	done
	scripts/pose_appli.sh "$MODELE" Enorme    "$BIB/libeprouvette_a.so" EPRV 1000000 || exit 2
	scripts/pose_appli.sh "$MODELE" Minuscule "$BIB/libeprouvette_a.so" EPRV 1       || exit 2
	scripts/pose_appli.sh "$MODELE" Tordue    "$BIB/libeprouvette_a.so" EPRV 256     || exit 2
	scripts/pose_appli.sh "$MODELE" Nue       "$BIB/libeprouvette_a.so" EPRV 256     || exit 2
	scripts/pose_appli.sh "$MODELE" Fantome   "$BIB/libeprouvette_absente.so" EPRV 256 || exit 2
) > "$TRAVAIL/poses.txt" 2>&1 || { echo "POSE DES APPLICATIONS EN ECHEC"; cat "$TRAVAIL/poses.txt"; exit 2; }
[ -n "${KALINDA_MODELE:-}" ] && cp "$MODELE" "$KALINDA_MODELE.$$" && mv "$KALINDA_MODELE.$$" "$KALINDA_MODELE"
fi

: > "$SORTIE"
ECHECS=0; NB=0
for S in $SCENES; do
	NB=$(( NB + 1 ))
	cp "$MODELE" "$TRAVAIL/FA"
	echo "$S" > "$TRAVAIL/ESSAI_CHARGEUR.PARAM"
	( cd "$TRAVAIL" && printf 'I FA\n' | timeout "$TEMPS" "$RACINE/essai_chargeur_x86_64_X11" ) 2>&1 \
		| tr -d '\0' | sed 's/DISK (I(nsert) nom > //g' | grep -av '^$\|^MOUNT \|^SYNC_FLUSH ' > "$TRAVAIL/scene.txt"
	python3 "$RACINE/scripts/verifie_volume.py" "$TRAVAIL/FA" -c -v > "$TRAVAIL/volume.txt" 2>&1; CODE=$?
	python3 "$RACINE/scripts/verifie_ressources.py" "$TRAVAIL/FA" -v > "$TRAVAIL/ressources.txt" 2>&1; CODE2=$?
	[ "$S" = 10 ] && CODE2=0									#| LA SCENE 10 ABIME EXPRES UN FICHIER DE RESSOURCES
	{ echo "=== SCENE $S"; cat "$TRAVAIL/scene.txt" "$TRAVAIL/volume.txt" "$TRAVAIL/ressources.txt"; } >> "$SORTIE"
	grep -a "^SCENE" "$TRAVAIL/scene.txt" || echo "SCENE $S"
	if grep -aq "^BILAN 0 ECHEC" "$TRAVAIL/scene.txt" && [ $CODE = 0 ] && [ $CODE2 = 0 ]; then
		:
	else
		ECHECS=$(( ECHECS + 1 ))
		grep -a "^  ECHEC\|^raised" "$TRAVAIL/scene.txt" | head -12
		grep -aq "^BILAN" "$TRAVAIL/scene.txt" || echo "  PAS DE BILAN (BANC ARRETE : EXCEPTION, OU JETON JAMAIS RENDU)"
		[ $CODE = 0 ] || grep -a "^DEFAUT\|DEFAUT(S)\|pas un volume" "$TRAVAIL/volume.txt" | head -8
		[ $CODE2 = 0 ] || grep -a "^DEFAUT\|DEFAUT(S)" "$TRAVAIL/ressources.txt" | head -8
		[ -n "$GARDE" ] && mkdir -p "$GARDE" && cp "$TRAVAIL/FA" "$GARDE/FA_scene_$S" && cp "$TRAVAIL/scene.txt" "$GARDE/scene_$S.txt"
	fi
	pkill -f essai_chargeur_x86_64_X11 2>/dev/null
done
echo "BILAN $ECHECS SCENE(S) EN ECHEC SUR $NB (SORTIE $SORTIE)"
[ $ECHECS = 0 ]
