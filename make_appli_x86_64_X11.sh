#!/bin/bash
#	MAKE_APPLI_X86_64_X11.SH	CONSTRUCTION D'UNE APPLICATION KALINDA EN BIBLIOTHEQUE PARTAGEE DE L'HOTE (DEMONSTRATEUR 4)
#
#	USAGE		./make_appli_x86_64_X11.sh NOM        (src/appli/NOM.adb, PROCEDURE PRINCIPALE SANS PARAMETRE)
#	PRODUIT		appli_x86_64_X11/libNOM.so
#
#	L'APPLICATION EST COMPILEE AVEC L'INTERFACE DE KALINDA (src/api, src/api_bdy) ET LA VERSION APPLICATION DE
#	L'IMPLANTATION (src/impl_appl : DISPATCH A BASE ECRITE PAR LE CHARGEUR, CORPS IMPL VIDES), JAMAIS AVEC
#	src/hide NI src/impl_sys. LES PARTICULARITES DE GNAT SONT ICI ET DANS CHARGEUR_HOTE, NULLE PART AILLEURS :
#	  -fPIC                CODE INDEPENDANT DE LA POSITION
#	  gnatbind -n -LNOM    PAS DE PROGRAMME PRINCIPAL ; ELABORATION ET FINALISATION DANS NOMinit ET NOMfinal
#	  -shared, -lgnat      LE RUNTIME GNAT PARTAGE AVEC LE SYSTEME (UN SEUL RUNTIME DANS LE PROCESSUS)
#	  -Bsymbolic           LES REFERENCES INTERNES DE LA BIBLIOTHEQUE RESTENT LES SIENNES

set -e
NOM=$(echo "${1:?NOM DE L APPLICATION}" | tr A-Z a-z)
RACINE=$(cd "$(dirname "$0")" && pwd)
OBJ=$RACINE/build_appli_x86_64_X11/$NOM
mkdir -p "$OBJ" "$RACINE/appli_x86_64_X11"
cd "$OBJ"

SRCS="-I$RACINE/src/appli -I$RACINE/src/impl_appl -I$RACINE/src/api -I$RACINE/src/api_bdy"
gnatmake -q -c -a -gnat83 -g -fPIC $SRCS -D "$OBJ" "$RACINE/src/appli/$NOM.adb"
gnatbind -n -L$NOM -shared -I- $SRCS -aO"$OBJ" $NOM.ali
gcc -c -fPIC -g b~$NOM.adb
gcc -shared -Wl,-Bsymbolic -o "$RACINE/appli_x86_64_X11/lib$NOM.so" *.o -lgnat
echo "APPLICATION  $RACINE/appli_x86_64_X11/lib$NOM.so"
