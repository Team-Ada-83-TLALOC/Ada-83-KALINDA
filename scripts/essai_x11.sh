#!/bin/bash
#         ESSAI_X11.SH      BANC D'ESSAI SANS ECRAN POUR systeme_x86_64_X11
#
#         LANCE KALINDA SUR UN ECRAN VIRTUEL XVFB, INSERE UNE COPIE DU VOLUME FA.xz,
#         JOUE UN SCENARIO A LA SOURIS (XDOTOOL) ET ENREGISTRE CAPTURES ET TRACES.
#         LE FICHIER FA DE TRAVAIL N'EST JAMAIS TOUCHE.
#
#         USAGE       scripts/essai_x11.sh [ bureau | application | liasse | menus | ouvrir | double_clic | fenetre | dossier | renommer | volume | position | retaille | defilement | icones | edition | depots | dupliquer | deux_volumes | infos | ranger | copie_fb | clignotement | initialiser | illisible | bureau_pose | remplacer | corbeille | arret | multiprogramme | barres | accessoires | fichiers | ejecter | dossiers | liste | occupe | refus | ouverts | remettre | ferme | lancements | fenetres | controles | choix | dialogues ]          (DEFAUT : bureau)
#         SORTIE      essais/AAAAMMJJ_HHMMSS_SCENARIO/  (*.png, console.txt, resume.txt, piles.txt)
#         PAQUETS     xvfb xdotool imagemagick xz-utils (gdb facultatif, pour piles.txt)
#
#         LES COORDONNEES DES SCENARIOS SONT CELLES DE L'ECRAN KALINDA (1024 x 768),
#         RELATIVES A LA FENETRE "KALINDA - ecran" ET NON A L'ECRAN XVFB.

set -u

RACINE=$(cd "$(dirname "$0")/.." && pwd)
EXE=$RACINE/systeme_x86_64_X11
SCENARIO=${1:-bureau}
ECRAN=${KALINDA_ECRAN:-:77}
SORTIE=$RACINE/essais/$(date +%Y%m%d_%H%M%S)_$SCENARIO
TRAVAIL=$(mktemp -d)
NCAPT=0

for OUTIL in Xvfb xdotool import xz; do
	command -v $OUTIL >/dev/null || { echo "OUTIL ABSENT : $OUTIL"; exit 2; }
done
[ -x "$EXE" ]               || { echo "EXECUTABLE ABSENT : $EXE (LANCER make_x86_64_linux_X11.sh)"; exit 2; }
[ -f "$RACINE/FA.xz" ]      || { echo "VOLUME DE REFERENCE ABSENT : $RACINE/FA.xz"; exit 2; }

mkdir -p "$SORTIE"
xz -dc "$RACINE/FA.xz" > "$TRAVAIL/FA"
cp "$TRAVAIL/FA" "$TRAVAIL/FB"								#| SECOND DISQUE (LECTEUR FLOPPY_B, "I FB")
if [ "$SCENARIO" = application ] || [ "$SCENARIO" = liasse ] || [ "$SCENARIO" = multiprogramme ] || [ "$SCENARIO" = barres ] \
   || [ "$SCENARIO" = accessoires ] || [ "$SCENARIO" = fichiers ] || [ "$SCENARIO" = ejecter ] \
   || [ "$SCENARIO" = liste ] || [ "$SCENARIO" = occupe ] || [ "$SCENARIO" = refus ] || [ "$SCENARIO" = lancements ] || [ "$SCENARIO" = controles ]; then							#| BONJOUR (ET L'HORLOGE) POSES SUR FA (DEMONSTRATEUR 4, LOTS 4B A 5C)
	{ "$RACINE/make_appli_x86_64_X11.sh" bonjour \
	  && "$RACINE/scripts/pose_appli.sh" "$TRAVAIL/FA" Bonjour "$RACINE/appli_x86_64_X11/libbonjour.so" BJOR 256 \
	       "$RACINE/src/appli/bonjour.pbm" TEXT "$RACINE/src/appli/bonjour_texte.pbm" \
	  && "$RACINE/scripts/pose_document.sh" "$TRAVAIL/FA" Lettre TEXT BJOR "Ch"$'\xe8'"re Kalinda, ceci est une lettre." \
	  && "$RACINE/scripts/pose_document.sh" "$TRAVAIL/FA" Orphelin TEXT ZZZZ "Personne ne m'a cr"$'\xe9\xe9'"."; } \
	  > "$SORTIE/appli.txt" 2>&1 || { echo "APPLICATION BONJOUR : CONSTRUCTION OU POSE EN ECHEC (VOIR appli.txt)"; exit 2; }
fi
if [ "$SCENARIO" = multiprogramme ] || [ "$SCENARIO" = barres ]; then			#| ET L'HORLOGE (LOTS 5A ET 5B)
	{ "$RACINE/make_appli_x86_64_X11.sh" horloge \
	  && "$RACINE/scripts/pose_appli.sh" "$TRAVAIL/FA" Horloge "$RACINE/appli_x86_64_X11/libhorloge.so" HORL 128 \
	       "$RACINE/src/appli/horloge.pbm"; } \
	  >> "$SORTIE/appli.txt" 2>&1 || { echo "APPLICATION HORLOGE : CONSTRUCTION OU POSE EN ECHEC (VOIR appli.txt)"; exit 2; }
fi
if [ "$SCENARIO" = fichiers ]; then							#| UNE NOTE RANGEE DANS LE DOSSIER Papiers (LOT 5D)
	KALINDA_DOSSIER=Papiers "$RACINE/scripts/pose_document.sh" "$TRAVAIL/FA" Note TEXT BJOR "Une note rang"$'\xe9'"e dans Papiers." \
	  >> "$SORTIE/appli.txt" 2>&1 || { echo "NOTE : POSE EN ECHEC (VOIR appli.txt)"; exit 2; }
fi
if [ "$SCENARIO" = dossiers ] || [ "$SCENARIO" = liste ] || [ "$SCENARIO" = ouverts ] || [ "$SCENARIO" = remettre ] || [ "$SCENARIO" = ferme ]; then				#| L'APPLICATION D'ESSAI Dossiers ET TROIS DOSSIERS (LOT 5F)
	{ "$RACINE/make_appli_x86_64_X11.sh" dossiers \
	  && "$RACINE/scripts/pose_appli.sh" "$TRAVAIL/FA" Dossiers "$RACINE/appli_x86_64_X11/libdossiers.so" DOSS 128 \
	  && for D in Ancien Partant Vide; do
		KALINDA_DOSSIER=$D "$RACINE/scripts/pose_document.sh" "$TRAVAIL/FA" Note TEXT BJOR "Une note dans $D." || exit 1
	     done; } \
	  >> "$SORTIE/appli.txt" 2>&1 || { echo "APPLICATION DOSSIERS : CONSTRUCTION OU POSE EN ECHEC (VOIR appli.txt)"; exit 2; }
fi
if [ "$SCENARIO" = occupe ]; then							#| BONJOUR AUSSI SUR FB (LOT 5F)
	"$RACINE/scripts/pose_appli.sh" "$TRAVAIL/FB" Bonjour "$RACINE/appli_x86_64_X11/libbonjour.so" BJOR 256 \
	  "$RACINE/src/appli/bonjour.pbm" TEXT "$RACINE/src/appli/bonjour_texte.pbm" \
	  >> "$SORTIE/appli.txt" 2>&1 || { echo "BONJOUR SUR FB : POSE EN ECHEC (VOIR appli.txt)"; exit 2; }
fi
if [ "$SCENARIO" = accessoires ]; then							#| L'HORLOGE EN ACCESSOIRE DE BUREAU (LOT 5C)
	{ "$RACINE/make_appli_x86_64_X11.sh" horloge \
	  && KALINDA_DOSSIER=Accessoires "$RACINE/scripts/pose_appli.sh" "$TRAVAIL/FA" Horloge \
	       "$RACINE/appli_x86_64_X11/libhorloge.so" HORL 128 "$RACINE/src/appli/horloge.pbm"; } \
	  >> "$SORTIE/appli.txt" 2>&1 || { echo "ACCESSOIRE HORLOGE : CONSTRUCTION OU POSE EN ECHEC (VOIR appli.txt)"; exit 2; }
fi

#         ARRET PROPRE QUOI QU'IL ARRIVE
arreter() {
	[ -n "${KPID:-}" ] && kill $KPID 2>/dev/null
	[ -n "${XPID:-}" ] && kill $XPID 2>/dev/null
	exec 3>&- 2>/dev/null
	rm -rf "$TRAVAIL"
}
trap arreter EXIT

#         ECRAN VIRTUEL
Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 &
XPID=$!
sleep 1
export DISPLAY=$ECRAN

#         KALINDA, AVEC SON ENTREE CLAVIER SUR UN TUBE NOMME (POUR L'INVITE DISK)
mkfifo "$TRAVAIL/entree"
( cd "$TRAVAIL" && exec "$EXE" ) < "$TRAVAIL/entree" > "$SORTIE/console.txt" 2>&1 &
KPID=$!
exec 3> "$TRAVAIL/entree"

WIN=""
for N in $(seq 1 50); do
	WIN=$(xdotool search --name 'KALINDA - ecran' 2>/dev/null | head -1)
	[ -n "$WIN" ] && break
	sleep 0.2
done
[ -n "$WIN" ] || { echo "FENETRE KALINDA INTROUVABLE"; exit 1; }

#         PRIMITIVES DE SCENARIO (COORDONNEES KALINDA)
vivant()  { kill -0 $KPID 2>/dev/null; }
attendre(){ sleep ${1:-1}; }
capture() { vivant || return; NCAPT=$((NCAPT+1)); import -window "$WIN" "$SORTIE/$(printf %02d $NCAPT)_$1.png"; }
aller()   { vivant && xdotool mousemove --window "$WIN" $1 $2; }
clic()    { aller $1 $2 && xdotool click 1; }
dbl_clic(){ aller $1 $2 && xdotool click --repeat 2 --delay 120 1; }
menu()    {                                                             #| menu XTITRE YARTICLE NOM : TIRER DU TITRE A L'ARTICLE
	vivant || return
	aller $1 10; xdotool mousedown 1; attendre 0.4
	aller $1 $2; attendre 0.4; capture "$3"; xdotool mouseup 1; attendre 1
}
touche()  { vivant || return; timeout 5 xdotool windowfocus "$WIN" 2>/dev/null; xdotool key "$1"; attendre 1; }	#| LOT 6M : touche alt+n (LA TOUCHE COMMANDE EST ALT)
taper()   { vivant || return; timeout 5 xdotool windowfocus "$WIN" 2>/dev/null; timeout 20 xdotool type --delay 80 "$1"; attendre 0.5; }
tirer()   {                                                             #| tirer X1 Y1 X2 Y2 : GLISSER BOUTON ENFONCE
	vivant || return
	aller $1 $2; xdotool mousedown 1; attendre 0.3
	for P in 1 2 3 4 5 6 7 8; do aller $(( $1 + ($3-$1)*P/8 )) $(( $2 + ($4-$2)*P/8 )); attendre 0.1; done
	attendre 0.3; xdotool mouseup 1; attendre 1
}
tirer_vu(){                                                             #| tirer_vu X1 Y1 X2 Y2 NOM : TIRER ET CAPTURER AVANT DE LACHER
	vivant || return
	aller $1 $2; xdotool mousedown 1; attendre 0.3
	for P in 1 2 3 4 5 6 7 8; do aller $(( $1 + ($3-$1)*P/8 )) $(( $2 + ($4-$2)*P/8 )); attendre 0.1; done
	attendre 0.5; capture "$5"; xdotool mouseup 1; attendre 1
}
appui()   { vivant || return; aller $1 $2; xdotool mousedown 1; attendre $3; xdotool mouseup 1; }	#| appui X Y SECONDES : BOUTON TENU
inserer() { echo "I FA" >&3; attendre 4; }
inserer_b(){ echo "I FB" >&3; attendre 4; }						#| DANS LE SECOND LECTEUR (LE PREMIER EST OCCUPE)
fin()     {                                                             #| fin SECONDES : ATTENDRE LA FIN DU PROCESSUS
	for N in $(seq 1 $((${1:-5}*5))); do vivant || break; sleep 0.2; done
}
cpu()     { top -b -n 2 -d 2 -p $KPID | awk -v P=$KPID '$1==P {c=$9} END {print c}'; }

#         POSITIONS CONNUES DU BUREAU (RELEVEES LE 03/12/2026)
X_FILE=135;   X_EDITION=195;   X_CLEANUP=260;   X_PLUME=96						#| BARRE DES MENUS EN FRANCAIS (LOT 3F)
X_DISQUE=980; Y_DISQUE=72
X_ACCESSOIRES=188; X_BONJOUR=258							#| SCENARIO accessoires (LOT 5C) : ORPHELIN 98, ACCESSOIRES 188, BONJOUR 258, LETTRE 338
Y_RESTART=135; Y_SHUTDOWN=155; Y_EJECTER=82; Y_INITIALISER=100
Y_NEW_FOLDER=30; Y_OPEN=48; Y_CLOSE=66; Y_INFO=101; Y_DUPLIQUER=119; Y_REMETTRE=137; Y_RANGER=30; Y_IMPRIMER=224	#| LOT 5H : REMETTRE EN PLACE
X_CORBEILLE=960; Y_CORBEILLE=705
X_ICONE1=113; Y_ICONE1=102							#| PREMIERE ICONE D'UNE FENETRE PAR DEFAUT
X_BV=231; Y_HAUT=87; Y_CURSEUR=101; Y_PAGE=125; Y_BAS=145				#| BARRE VERTICALE DE LA FENETRE REDUITE PAR LES SCENARIOS retaille ET defilement

#         SCENARIOS
attendre 2
case $SCENARIO in
	bureau)
		inserer
		capture bureau
		CPU_REPOS=$(cpu)
		;;
	menus)
		inserer
		menu $X_PLUME     30  plume
		menu $X_FILE      30  file
		menu $X_EDITION   30  edition
		menu $X_CLEANUP   30  cleanup
		;;
	ouvrir)
		inserer
		capture avant
		clic 500 400;                   attendre 1; capture deselection
		clic $X_DISQUE $Y_DISQUE;       attendre 1; capture selection
		menu $X_FILE 48 file_open;      attendre 3; capture apres_open
		clic 500 400;                   attendre 1; capture reponse_bureau
		fin 5
		;;
	double_clic)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture apres_double_clic
		clic 500 400;                   attendre 1; capture reponse_bureau
		fin 5
		;;
	fenetre)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture ouverte
		menu $X_FILE $Y_CLOSE file_close;   attendre 2; capture apres_close
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture reouverte
		clic 70 72;                     attendre 2; capture apres_case_fermeture
		;;
	dossier)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder;  attendre 2
		clic 300 250;                   attendre 1; capture fin_edition
		dbl_clic $X_ICONE1 $Y_ICONE1;   attendre 2; capture dossier_ouvert
		menu $X_FILE $Y_CLOSE close1;   attendre 1
		menu $X_FILE $Y_CLOSE close2;   attendre 2; capture tout_ferme
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture volume_rouvert
		menu $X_FILE $Y_NEW_FOLDER new_folder2; attendre 2; capture second_dossier
		;;
	renommer)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder;  attendre 2
		taper Archives;                 capture frappe
		clic 300 250;                   attendre 1; capture renomme
		menu $X_FILE $Y_NEW_FOLDER new_folder2; attendre 2
		taper Archives;                 clic 300 250; attendre 1; capture doublon_refuse
		xdotool key Return;             attendre 1; capture alerte_fermee		#| L'ALERTE "NOM DEJA PRIS" SE FERME PAR RETOUR
		menu $X_FILE $Y_CLOSE close;    attendre 2
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture relu_du_catalogue
		;;
	volume)
		inserer
		clic $X_DISQUE $Y_DISQUE;       attendre 1
		clic $X_DISQUE 92;              attendre 1; capture edition_nom_volume
		taper Disque;                   clic 500 400; attendre 2; capture volume_renomme
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture fenetre_du_volume
		;;
	position)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder;  attendre 2
		clic 300 250;                   attendre 1
		dbl_clic $X_ICONE1 $Y_ICONE1;   attendre 2; capture escalier
		menu $X_FILE $Y_CLOSE close1;   attendre 2
		tirer 300 70 500 300;           attendre 1; capture fenetre_deplacee
		menu $X_FILE $Y_CLOSE close2;   attendre 2
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture position_retrouvee
		;;
	defilement)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		tirer 452 322 230 160;          attendre 2					#| REDUITE D'ABORD : LES DOSSIERS FONT DES RANGEES
		for N in 1 2 3 4 5; do menu $X_FILE $Y_NEW_FOLDER new_folder$N; xdotool key Return; attendre 1; done	#| DE DEUX ET DEBORDENT VERS LE BAS
		capture reduite
		clic $X_BV $Y_BAS;              attendre 1; capture fleche_bas
		clic $X_BV $Y_BAS;              attendre 1; capture fleche_bas_2
		clic $X_BV $Y_HAUT;             attendre 1; capture fleche_haut
		clic $X_BV $Y_PAGE;             attendre 1; capture page_bas
		appui $X_BV $Y_HAUT 1;          attendre 1; capture appui_fleche_haut
		tirer $X_BV $Y_CURSEUR $X_BV 135;   attendre 1; capture curseur_tire
		tirer 150 70 400 300;           attendre 2; capture fenetre_deplacee
		menu $X_FILE $Y_CLOSE close;    attendre 2
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture rouverte
		;;
	icones)
		inserer
		tirer $X_DISQUE $Y_DISQUE 800 200;  attendre 2; capture disque_deplace
		dbl_clic 800 200;               attendre 2; capture ouvert
		menu $X_FILE $Y_NEW_FOLDER new_folder; attendre 1
		clic 400 300;                   attendre 1
		tirer $X_ICONE1 $Y_ICONE1 250 200;  attendre 2; capture dossier_deplace
		tirer 250 200 700 550;          attendre 2; capture dossier_vers_bureau
		;;
	depots)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder1; attendre 1; clic 400 300; attendre 1
		menu $X_FILE $Y_NEW_FOLDER new_folder2; attendre 1; clic 400 300; attendre 1; capture deux_dossiers
		tirer_vu 105 102 193 102 survol_dossier;  attendre 1; capture depose_dans_dossier	#| LE SECOND DOSSIER EST A DROITE DU PREMIER (RANGEES)
		dbl_clic 193 102;               attendre 2; capture dossier_ouvert
		tirer_vu 125 122 $X_CORBEILLE $Y_CORBEILLE survol_corbeille; attendre 1; capture jete
		dbl_clic $X_CORBEILLE $Y_CORBEILLE; attendre 2; capture corbeille_ouverte
		tirer 465 442 300 250;          attendre 2; capture remis_en_place
		tirer 300 250 $X_CORBEILLE $Y_CORBEILLE; attendre 2; capture rejete
		menu $X_CLEANUP $Y_OPEN vider;  attendre 2; capture corbeille_videe
		;;
	deux_volumes)
		inserer
		clic $X_DISQUE 92;              attendre 1; taper DisqueA; clic 600 500; attendre 1
		inserer_b;                      capture deux_disques
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder; attendre 1; clic 400 300; attendre 1
		tirer_vu 105 102 $X_DISQUE 135 survol_disque_b; attendre 2; capture copie_vers_b
		dbl_clic $X_DISQUE 135;         attendre 2; capture b_ouvert
		menu $X_FILE $Y_CLOSE close_b;  attendre 2
		tirer $X_DISQUE 135 $X_CORBEILLE $Y_CORBEILLE; attendre 2; capture b_jete
		clic $X_DISQUE $Y_DISQUE;       attendre 1
		menu $X_CLEANUP $Y_EJECTER eject_a; attendre 2; capture a_ejecte
		inserer;                        capture a_reinsere
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture a_rouvert
		;;
	commandes)									#| LOT 6M : LES EQUIVALENTS CLAVIER DES MENUS DU BUREAU
		inserer									#| (COMMANDE EST ALT) ; AVANT LE LOT, LES
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2;  capture volume_ouvert		#| TOUCHES DE MODIFICATION N'ARRIVAIENT PAS
		touche alt+n;                   attendre 1;  capture commande_n		#| DANS LES EVENEMENTS : RIEN NE SE PASSAIT
		clic 400 300;                   attendre 1
		clic $X_ICONE1 $Y_ICONE1;       attendre 1
		touche alt+i;                   attendre 2;  capture commande_i
		touche alt+w;                   attendre 2;  capture commande_w
		touche alt+a;                   attendre 1;  capture commande_a
		;;
	fenetres)									#| LOT 6N : UN DOSSIER DEJA OUVERT, ROUVERT
		inserer									#| DEPUIS LA FENETRE DU DISQUE : SA FENETRE
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2				#| PASSE DEVANT, ALLUMEE (RAYEE), ET CELLE DU
		touche alt+n;                   attendre 1				#| DISQUE EST ETEINTE (BRING_TO_FRONT LAISSAIT
		clic 400 300;                   attendre 1				#| LES RAYURES A L'ANCIENNE)
		dbl_clic $X_ICONE1 $Y_ICONE1;   attendre 2				#| LE DOSSIER S'OUVRE SUR LE DISQUE :
		tirer 250 70 650 370;           attendre 2;  capture dossier_ouvert	#| ECARTE A DROITE
		clic 150 250;                   attendre 2;  capture disque_devant
		dbl_clic $X_ICONE1 $Y_ICONE1;   attendre 2;  capture dossier_rouvert
		;;
	controles)									#| LOT 6O : DANS LE DIALOGUE D'OUVERTURE DE BONJOUR, UN
		inserer									#| BOUTON GRISE NE REPOND PAS (OUVRIR, EJECTER), UN BOUTON
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3				#| ENFONCE PUIS RELACHE DEHORS NON PLUS (ANNULER) ; LE
		dbl_clic 178 100;               attendre 4				#| DIALOGUE NE SE FERME QU'AU CLIC SUR ANNULER
		menu 145 30 ouvrir;             attendre 3;  capture dialogue
		clic 685 374;                   attendre 2;  capture ouvrir_grise
		clic 685 236;                   attendre 2;  capture ejecter_grise
		aller 685 406; xdotool mousedown 1; attendre 0.8; capture annuler_tenu
		aller 560 330;                  attendre 0.8; capture annuler_quitte
		xdotool mouseup 1;              attendre 2;  capture relache_dehors
		clic 685 406;                   attendre 2;  capture annule
		;;
	choix)										#| LOT 6P : LE BOUTON RELACHE A COTE DU MENU DEROULE NE
		inserer									#| CHOISIT RIEN (IL CHOISISSAIT LA LIGNE DE CETTE HAUTEUR :
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3;  capture volume_ouvert	#| ICI Fermer) ; UN CLIC DANS LA BARRE, HORS DES TITRES,
		aller 135 10; xdotool mousedown 1; attendre 0.4				#| REVIENT AU RELACHER (LE BUREAU NE REPONDAIT PLUS
		aller 135 65; attendre 0.4; aller 480 65; attendre 0.6; capture a_cote_du_menu	#| JUSQU'AU PASSAGE DU POINTEUR SUR UN TITRE)
		xdotool mouseup 1;              attendre 2;  capture relache_a_cote
		aller 900 10; xdotool mousedown 1; attendre 0.4; xdotool mouseup 1; attendre 1
		clic 960 705;                   attendre 2;  capture clic_sur_la_corbeille
		aller 135 10; attendre 1; aller 600 400; attendre 2; capture apres_un_titre
		;;
	dialogues)									#| LOT 6Q : DANS LA CONFIRMATION D'INITIALISER, ECHAP VAUT
		inserer									#| ANNULER ET RETOUR VAUT OK ; DANS LE DIALOGUE DU NOM,
		inserer_b;                      capture fb_monte			#| COMMANDE-A N'EST PAS FRAPPE, TAB SELECTIONNE TOUT LE
		menu $X_CLEANUP $Y_INITIALISER initialize; attendre 2; capture confirmation	#| CHAMP (LA FRAPPE LE REMPLACE), RETOUR VAUT OK
		xdotool key Escape;             attendre 2; capture echap_annule
		menu $X_CLEANUP $Y_INITIALISER initialize2; attendre 2
		xdotool key Return;             attendre 2; capture retour_vaut_ok
		xdotool key alt+a;              attendre 0.5; taper Neuf; capture nom_tape
		xdotool key Tab;                attendre 0.5; taper Autre; capture tab_puis_frappe
		xdotool key Return;             attendre 8; capture initialise
		;;
	infos)
		inserer
		clic $X_DISQUE $Y_DISQUE;       attendre 1
		menu $X_FILE $Y_INFO info_volume; attendre 2; capture info_volume
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder; attendre 1; clic 400 300; attendre 1
		clic $X_ICONE1 $Y_ICONE1;       attendre 1
		menu $X_FILE $Y_INFO info_dossier; attendre 2; capture info_dossier
		menu $X_FILE $Y_CLOSE close_info; attendre 2; capture info_fermee
		clic $X_ICONE1 $Y_ICONE1;       attendre 1
		menu $X_FILE $Y_INFO info_rouverte; attendre 2; capture info_rouverte
		clic $X_CORBEILLE $Y_CORBEILLE; attendre 1
		menu $X_FILE $Y_INFO info_corbeille; attendre 2; capture info_corbeille
		;;
	copie_fb)
		inserer
		inserer_b;                      capture deux_disques		#| FB EST UNE COPIE DE FA (MEME NOM, MEME DATE) : UN AUTRE VOLUME
		dbl_clic $X_DISQUE 135;         attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder; clic 400 300; attendre 1; capture dossier_dans_fb
		menu $X_FILE $Y_CLOSE close;    attendre 2
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture fa_intact		#| FA NE MONTRE PAS LE DOSSIER CREE DANS FB
		;;
	initialiser)
		inserer
		inserer_b;                      capture fb_monte		#| FB EST SELECTIONNE ; FA EST LE VOLUME DE DEMARRAGE
		menu $X_CLEANUP $Y_INITIALISER initialize; attendre 2; capture confirmation
		clic 377 288;                   attendre 2; capture nom
		taper Neuf;                     capture nom_tape
		clic 367 288;                   attendre 8; capture initialise
		dbl_clic $X_DISQUE 135;         attendre 2; capture ouvert
		;;
	illisible)
		inserer
		head -c 1474560 /dev/zero > "$TRAVAIL/FC"				#| UN DISQUE VIERGE : ILLISIBLE, LE FINDER PROPOSE DE L'INITIALISER
		echo "I FC" >&3;                attendre 4; capture illisible
		clic 377 288;                   attendre 2; capture nom
		taper Vierge;                   clic 367 288; attendre 8; capture initialise
		clic 500 400;                   attendre 1; capture deselection	#| LES DEUX ICONES DE DISQUE INTACTES
		;;
	bureau_pose)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder; attendre 1; clic 400 300; attendre 1
		tirer_vu $X_ICONE1 $Y_ICONE1 700 450 survol_bureau; attendre 2; capture pose	#| LE DOSSIER SORT DE LA FENETRE, POSE SUR LE BUREAU
		menu $X_FILE $Y_CLOSE close;    attendre 2; capture fenetre_fermee
		dbl_clic 700 450;               attendre 2; capture dossier_du_bureau_ouvert
		menu $X_FILE $Y_CLOSE close2;   attendre 2
		clic $X_DISQUE $Y_DISQUE;       attendre 1
		menu $X_CLEANUP $Y_EJECTER eject; attendre 2; capture ejecte		#| LE DOSSIER POSE SE GRISE AVEC SON VOLUME
		inserer;                        capture reinsere
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture racine		#| LA RACINE NE LE MONTRE PAS : IL EST SUR LE BUREAU
		tirer 700 450 300 250;          attendre 2; capture rentre		#| REMIS DANS LA FENETRE DU VOLUME
		;;
	remplacer)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder1; attendre 1; clic 400 300; attendre 1
		menu $X_FILE $Y_NEW_FOLDER new_folder2; attendre 1; clic 400 300; attendre 1
		dbl_clic 193 102;               attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder3; attendre 1; clic 400 300; attendre 1; capture meme_nom_dedans
		menu $X_FILE $Y_CLOSE close;    attendre 2
		tirer $X_ICONE1 $Y_ICONE1 193 102; attendre 2; capture remplacer		#| "SANS TITRE" EXISTE DANS "SANS TITRE 2" : REMPLACER ?
		clic 377 288;                   attendre 2; capture remplace
		dbl_clic 193 102;               attendre 2; capture contenu
		;;
	clignotement)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder; attendre 1
		taper Ab;                       aller 400 300; attendre 1
		for N in 1 2 3 4 5 6; do capture trait_$N; sleep 0.3; done
		;;
	ranger)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		for N in 1 2 3; do menu $X_FILE $Y_NEW_FOLDER new_folder$N; clic 400 300; attendre 1; done
		tirer $X_ICONE1 $Y_ICONE1 330 260; attendre 1
		tirer 193 102 160 250;          attendre 1; capture desordre
		menu $X_CLEANUP $Y_RANGER ranger; attendre 2; capture rangee
		menu $X_FILE $Y_CLOSE close;    attendre 2
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2; capture rouverte
		;;
	dupliquer)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder1; attendre 1; clic 400 300; attendre 1
		menu $X_FILE $Y_NEW_FOLDER new_folder2; attendre 1; clic 400 300; attendre 1
		tirer 105 102 112 153;          attendre 1
		clic 112 153;                   attendre 1
		menu $X_FILE $Y_DUPLIQUER dupliquer; attendre 2; capture copie
		dbl_clic 128 169;               attendre 2; capture copie_ouverte
		menu $X_FILE $Y_CLOSE close;    attendre 2
		clic 128 192;                   attendre 1; xdotool key Left
		for N in 1 2 3 4 5 6; do xdotool key Delete; sleep 0.1; done; xdotool key Return; attendre 1; capture renommee
		;;
	edition)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		menu $X_FILE $Y_NEW_FOLDER new_folder; attendre 1
		taper Abc;                      xdotool key Return; attendre 1; capture retour
		clic 300 250;                   attendre 1
		clic $X_ICONE1 124;             attendre 1; capture clic_nom
		taper Z;                        capture frappe_z
		for N in 1 2 3 4 5 6 7 8; do xdotool key BackSpace; sleep 0.1; done; attendre 1; capture nom_vide
		taper Nom;                      capture nom
		clic 108 124;                   attendre 1; taper x; capture clic_dans_nom
		xdotool key Left Left;          taper y; capture fleches
		xdotool key Delete Delete Tab Escape; attendre 1; capture suppr
		taper aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa; capture nom_long
		clic 300 250;                   attendre 1; capture fin_edition
		clic $X_DISQUE 92;              attendre 1; taper Vol; capture edition_volume
		clic 300 250;                   attendre 1; capture clic_fenetre
		clic $X_ICONE1 124;             attendre 1; taper Q; capture edition_fenetre
		clic $X_DISQUE 92;              attendre 1; capture clic_nom_volume
		taper R;                        clic 600 500; attendre 1; capture clic_bureau
		;;
	retaille)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 2
		for N in 1 2 3; do menu $X_FILE $Y_NEW_FOLDER new_folder$N; clic 300 250; done
		capture trois_dossiers
		tirer 452 322 230 160;          attendre 2; capture fenetre_reduite
		tirer 230 162 520 400;          attendre 2; capture fenetre_agrandie
		;;
	corbeille)
		inserer
		dbl_clic $X_CORBEILLE $Y_CORBEILLE; attendre 2; capture corbeille_ouverte
		menu $X_FILE $Y_CLOSE close;    attendre 2; capture corbeille_fermee
		;;
	arret)
		inserer
		menu $X_CLEANUP $Y_SHUTDOWN shutdown
		fin 5
		;;
	application)										#| DEMONSTRATEUR 4, LOTS 4A ET 4B : APPLICATION ET DOCUMENTS
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture volume		#| ORPHELIN, BONJOUR, LETTRE (PLACES PAR LE BUREAU)
		dbl_clic 258 100;               attendre 4; capture lettre		#| UN DOCUMENT : SON CREATEUR BONJOUR LE RECOIT
		clic 400 200;                   attendre 2; capture retour		#| CLIC DANS SA FENETRE : FIN NORMALE
		dbl_clic 178 100;               attendre 4; capture bonjour		#| L'APPLICATION SEULE : AUCUN DOCUMENT
		clic 163 100;                   attendre 2; capture exit_to_shell	#| CASE DE FERMETURE : EXIT_TO_SHELL
		clic 178 100;                   attendre 1
		menu $X_FILE $Y_INFO info_bonjour; attendre 2; capture info_bonjour	#| MEMOIRE : 256 KO (RESSOURCE DE TAILLE)
		menu $X_FILE $Y_CLOSE close_info; attendre 2
		clic 258 100;                   attendre 1
		menu $X_FILE $Y_INFO info_lettre; attendre 2; capture info_lettre	#| GENRE : DOCUMENT BONJOUR
		menu $X_FILE $Y_CLOSE close_info; attendre 2
		dbl_clic 98 100;                attendre 3; capture orphelin		#| CREATEUR INTROUVABLE : ALERTE
		xdotool key Return;             attendre 2
		dbl_clic 178 100;               attendre 3
		taper e;                        attendre 2; capture alerte		#| EXCEPTION DANS L'APPLICATION
		xdotool key Return;             attendre 2; capture apres_alerte
		;;
	liasse)											#| LOT 4C : ICONES DE LA LIASSE, TAILLE TAPEE DANS LES
		inserer										#| INFORMATIONS, IMPRIMER, DEPOT SUR L'APPLICATION, RENOMMAGE
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture icones		#| BONJOUR ET LETTRE AVEC LES ICONES DE LA LIASSE
		clic 178 100;                   attendre 1
		menu $X_FILE $Y_INFO info;      attendre 2; capture info
		clic 156 203;                   attendre 1				#| DANS LE CHAMP DE TAILLE, APRES "256"
		for N in 1 2 3; do xdotool key BackSpace; sleep 0.1; done
		taper 320;                      capture taille_tapee
		menu $X_FILE $Y_CLOSE fermer;   attendre 2				#| ENREGISTREE A LA FERMETURE
		clic 178 100;                   attendre 1
		menu $X_FILE $Y_INFO info_relue; attendre 2; capture taille_relue
		menu $X_FILE $Y_CLOSE fermer2;  attendre 2
		dbl_clic 178 100;               attendre 4; capture zone_320		#| LA CONSOLE DIT "ZONE DE 320 KO"
		clic 400 200;                   attendre 2
		clic 258 100;                   attendre 1
		menu $X_FILE $Y_IMPRIMER imprimer; attendre 1; capture impression	#| BONJOUR IMPRIME LETTRE ET SE TERMINE SEUL
		attendre 3;                     capture apres_impression
		tirer_vu 258 100 178 100 survol_appli; attendre 4; capture depot	#| LETTRE LACHEE SUR BONJOUR : IL LA RECOIT
		clic 400 200;                   attendre 2
		clic 178 122;                   attendre 1; taper Salut; clic 600 500; attendre 2; capture renommee
		clic 178 100;                   attendre 1
		menu $X_FILE $Y_INFO info_salut; attendre 2; capture info_salut	#| SA PARTIE RESSOURCES L'A SUIVI : 320 KO
		menu $X_FILE $Y_CLOSE fermer3;  attendre 2
		dbl_clic 258 100;               attendre 4; capture lettre_par_salut	#| LE CREATEUR BJOR EST MAINTENANT "Salut"
		clic 400 200;                   attendre 2
		menu $X_FILE $Y_NEW_FOLDER dossier; attendre 1; clic 400 300; attendre 1
		tirer 178 100 338 100;          attendre 2; capture range		#| SALUT RANGE DANS LE DOSSIER, SA PARTIE RESSOURCES AVEC LUI
		dbl_clic 338 100;               attendre 3; capture dossier_ouvert
		clic 112 114;                   attendre 1
		menu $X_FILE $Y_INFO info_dossier; attendre 2; capture info_rangee	#| TOUJOURS 320 KO
		menu $X_FILE $Y_CLOSE fermer4;  attendre 2
		inserer_b
		clic 600 500;                   attendre 1				#| B EST SELECTIONNE A SON MONTAGE : UNE CIBLE NE L'EST PAS
		clic 112 114;                   attendre 1
		tirer_vu 112 114 $X_DISQUE 135 survol_b; attendre 4; capture copie_vers_b	#| COPIE SUR LE SECOND DISQUE
		dbl_clic $X_DISQUE 135;         attendre 3; capture b_ouvert		#| SA LIASSE ENREGISTREE DANS LE Desktop DE B : SON ICONE
		;;
	multiprogramme)										#| LOT 5A : PLUSIEURS PROGRAMMES (BONJOUR, HORLOGE,
		inserer										#| PLACES : ORPHELIN 98, BONJOUR 178, HORLOGE 258, LETTRE 338)
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture volume
		dbl_clic 258 100;               attendre 4; capture horloge		#| L'HORLOGE LANCEE PASSE DEVANT, LE BUREAU DERRIERE
		clic 300 250;                   attendre 3; capture bureau_devant	#| CLIC DANS LA FENETRE DU BUREAU : IL REPASSE DEVANT
		attendre 2;                     capture horloge_tourne			#| L'HORLOGE, DERRIERE, AVANCE TOUJOURS
		menu 40 30 menu_programmes;     attendre 3; capture horloge_devant	#| LE MENU DES PROGRAMMES : L'HORLOGE
		clic 300 250;                   attendre 2
		dbl_clic 178 100;               attendre 4; capture bonjour		#| BONJOUR : TROIS PROGRAMMES
		menu 40 48 menu_depuis_bonjour; attendre 3; capture horloge_devant_2	#| DEPUIS BONJOUR : BUREAU, PUIS HORLOGE
		clic 709 410;                   attendre 3; capture horloge_finie	#| SA CASE DE FERMETURE : BONJOUR REVIENT DEVANT
		taper e;                        attendre 3; capture alerte		#| EXCEPTION DANS BONJOUR : LE BUREAU LA SIGNALE
		xdotool key Return;             attendre 2; capture fin
		;;
	barres)										#| LOT 5B : BARRE DES MENUS PAR PROGRAMME, UN SEUL EXEMPLAIRE,
		inserer									#| DOCUMENTS A UN PROGRAMME QUI TOURNE, ETEINDRE AVEC DES
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture volume		#| PROGRAMMES OUVERTS (ORPHELIN 98, BONJOUR 178, HORLOGE 258,
		dbl_clic 258 100;               attendre 4; capture horloge		#| LETTRE 338)
		menu 145 30 quitter_horloge;    attendre 3; capture horloge_quittee	#| SA BARRE : FICHIER, QUITTER
		dbl_clic 258 100;               attendre 4
		dbl_clic 178 100;               attendre 2; capture bonjour		#| BONJOUR DEVANT, SA BARRE
		taper i;                        attendre 1				#| LOT 5F : BONJOUR IGNORERA LA DEMANDE DE FIN
		attendre 3;                     capture horloge_derriere		#| L'HORLOGE AVANCE DERRIERE
		clic 60 200;                    attendre 2				#| LE BUREAU DEVANT
		dbl_clic 338 100;               attendre 3; capture lettre		#| LA LETTRE VA A BONJOUR QUI TOURNE (OPEN_EVENT)
		clic 60 200;                    attendre 2
		clic 258 100;                   attendre 1
		menu $X_FILE $Y_DUPLIQUER dupliquer; attendre 3; capture copie		#| COPIE DE HORLOGE : MEME BIBLIOTHEQUE
		menu $X_FILE $Y_OPEN ouvrir_copie; attendre 3; capture copie_ouverte	#| PAS DE SECOND EXEMPLAIRE : L'HORLOGE PASSE DEVANT
		clic 60 200;                    attendre 2
		menu $X_CLEANUP $Y_SHUTDOWN eteindre; attendre 2; capture fin_demandee	#| L'HORLOGE FINIT, BONJOUR, DEVANT, IGNORE LA DEMANDE
		attendre 6;                     capture forcer				#| LE BUREAU PROPOSE DE FORCER SA FIN
		xdotool key Return							#| OK : BONJOUR FINIT, ARRET
		fin 15
		;;
	accessoires)									#| LOT 5C : LE DOSSIER Accessoires ET LE MENU PLUME
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture volume		#| LE DOSSIER Accessoires (L'HORLOGE DEDANS)
		menu $X_PLUME 30 au_sujet;      attendre 2; capture a_propos_bureau	#| "Au sujet de KALINDA..." DEPUIS LE BUREAU
		xdotool key Return;             attendre 2
		menu $X_PLUME 66 plume_bureau;  attendre 4; capture horloge		#| L'HORLOGE LANCEE DEPUIS LE MENU PLUME
		menu 145 30 quitter_horloge;    attendre 3; capture horloge_quittee
		dbl_clic $X_BONJOUR 100;        attendre 4; capture bonjour
		menu $X_PLUME 66 plume_bonjour; attendre 4; capture horloge_depuis_bonjour	#| DEPUIS BONJOUR (LE BUREAU LA LANCE)
		menu $X_PLUME 30 au_sujet_horloge; attendre 2; capture a_propos_horloge	#| DANS L'HORLOGE : DEUX PROGRAMMES OUVERTS
		xdotool key Return;             attendre 2
		menu $X_PLUME 66 plume_encore;  attendre 3; capture un_seul_exemplaire	#| DEJA LANCEE : ELLE RESTE DEVANT, SEULE
		clic 60 200;                    attendre 2				#| LE BUREAU DEVANT
		tirer $X_BONJOUR 100 $X_ACCESSOIRES 100; attendre 3; capture bonjour_reste	#| BONJOUR TOURNE : SA PARTIE RESSOURCES EST OUVERTE,
		clic 490 200;                   attendre 2				#| IL RESTE A SA PLACE. SA FENETRE : IL PASSE DEVANT,
		clic 490 200;                   attendre 3				#| PUIS UN CLIC LE TERMINE
		clic 60 200;                    attendre 2
		tirer $X_BONJOUR 100 $X_ACCESSOIRES 100; attendre 3; capture bonjour_range	#| BONJOUR RANGE DANS Accessoires
		menu $X_PLUME 48 plume_deux;    attendre 2				#| LE MENU A DEUX ACCESSOIRES
		dbl_clic $X_ACCESSOIRES 100;    attendre 3; capture dossier_accessoires	#| LE DOSSIER OUVERT : BONJOUR ET L'HORLOGE
		;;
	fichiers)									#| LOT 5D : STANDARD FILE DANS BONJOUR
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture volume
		dbl_clic $X_BONJOUR 100;        attendre 4; capture bonjour
		menu 145 30 ouvrir;             attendre 3; capture dialogue_ouvrir	#| LE DOSSIER DE BONJOUR : Papiers ; Lettre, Orphelin
		dbl_clic 330 202;               attendre 3; capture dans_papiers		#| DOUBLE CLIC : DANS Papiers, LA NOTE
		aller 330 172; xdotool mousedown 1; attendre 0.5				#| L'EN-TETE DEROULE LE CHEMIN : REMONTER
		aller 330 187;                  attendre 0.5; capture chemin		#| A SANS TITRE
		xdotool mouseup 1;              attendre 3; capture remonte
		clic 540 202;                   attendre 1				#| LETTRE CHOISIE, OUVRIR
		clic 685 374;                   attendre 3; capture lettre_ouverte
		menu 145 48 enregistrer;        attendre 3; capture dialogue_enregistrer	#| NOM PROPOSE : Copie de Lettre
		taper Reponse;                  attendre 1; capture nom_tape
		xdotool key Return;             attendre 3; capture enregistre		#| Reponse ECRIT DANS SANS TITRE
		menu 145 48 enregistrer2;       attendre 3
		taper Reponse;                  attendre 1
		xdotool key Return;             attendre 3; capture remplacer		#| LE NOM EXISTE : REMPLACER ?
		xdotool key Return;             attendre 3; capture remplace
		menu 145 30 ouvrir2;            attendre 3; capture reponse_listee		#| Reponse DANS LA LISTE
		clic 685 204;                   attendre 3; capture niveau_bureau		#| LE BUREAU : LES VOLUMES
		clic 685 406;                   attendre 2				#| ANNULER
		menu 145 84 quitter;            attendre 3
		clic 73 70;                     attendre 2				#| LE BUREAU RELIT LE VOLUME : Reponse Y EST
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture volume_relu
		;;
	ejecter)									#| LOT 5E : EJECTER DANS STANDARD FILE, FENETRES RELUES
		inserer
		inserer_b
		clic $X_DISQUE 155;             attendre 1; taper Archives; clic 600 500; attendre 1	#| FB RENOMME, POUR LE DISTINGUER
		dbl_clic $X_DISQUE 135;         attendre 2				#| LA FENETRE D'Archives (FB)
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture deux_fenetres		#| PUIS CELLE DE SANS TITRE (FA), DEVANT
		dbl_clic 198 112;               attendre 4; capture bonjour			#| BONJOUR (PAS DE Papiers ICI : 2E ICONE)
		menu 145 48 enregistrer;        attendre 3
		taper Nouveau;                  attendre 1
		xdotool key Return;             attendre 3; capture enregistre		#| Nouveau DANS SANS TITRE, DONT LA FENETRE EST OUVERTE
		menu 145 30 ouvrir;             attendre 3
		clic 685 204;                   attendre 3; capture niveau_bureau		#| LES DEUX VOLUMES
		clic 330 202;                   attendre 1; capture archives_choisi		#| Archives (EN TETE) CHOISI : EJECTER ACTIF
		clic 685 236;                   attendre 4; capture ejecte			#| LE BUREAU L'EJECTE ; LA LISTE SUIT
		clic 685 406;                   attendre 2				#| ANNULER
		menu 145 84 quitter;            attendre 3; capture fin			#| SANS TITRE MONTRE Nouveau ; Archives GRISE, FERME
		;;
	dossiers)									#| LOT 5F : UN PROGRAMME DETRUIT, RENOMME, DEPLACE DES
		inserer									#| DOSSIERS DONT LES FENETRES SONT OUVERTES
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture volume		#| VIDE 93, ANCIEN 176, DOSSIERS 260, PARTANT 338
		dbl_clic 260 100;               attendre 4				#| L'APPLICATION D'ESSAI, SA FENETRE EN BAS A DROITE
		clic 300 250;                   attendre 2				#| LE BUREAU DEVANT
		tirer 250 70 250 420;           attendre 2				#| LA FENETRE DU VOLUME DESCEND : SES ICONES EN 452
		dbl_clic 338 452;               attendre 2				#| LES TROIS DOSSIERS OUVERTS, EN ESCALIER
		dbl_clic 176 452;               attendre 2
		dbl_clic 93 452;                attendre 2; capture trois_fenetres
		clic 900 600;                   attendre 2				#| L'APPLICATION DEVANT ; SON CLIC CHANGE LE CATALOGUE
		clic 900 600;                   attendre 4; capture apres		#| Vide FERME ; Ancien DEVIENT Renomme ; Partant Y PASSE
		clic 900 600;                   attendre 3; capture fin			#| ET GARDE SA FENETRE (LOT 5G)
		;;
	ouverts)									#| LOT 5G : LE BUREAU DEPLACE DES DOSSIERS OUVERTS
		inserer									#| (VIDE 93, ANCIEN 176, DOSSIERS 260, PARTANT 338)
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3
		tirer 250 70 250 420;           attendre 2				#| LA FENETRE DU VOLUME DESCEND : SES ICONES EN 452
		dbl_clic 338 452;               attendre 2
		dbl_clic 176 452;               attendre 2; capture deux_fenetres	#| Partant ET Ancien OUVERTS
		clic 400 620;                   attendre 1
		tirer 338 452 300 250;          attendre 2; capture partant_dans_ancien	#| Partant DANS LA FENETRE D'Ancien : IL GARDE LA SIENNE
		clic 400 620;                   attendre 1
		tirer 176 452 700 300;          attendre 2; capture ancien_sur_bureau	#| Ancien POSE SUR LE BUREAU, SA FENETRE RESTE
		dbl_clic 93 452;                attendre 2
		clic 400 620;                   attendre 1
		tirer 93 452 960 705;           attendre 2; capture vide_a_la_corbeille	#| Vide, OUVERT, A LA CORBEILLE : SA FENETRE SE FERME
		tirer $X_DISQUE $Y_DISQUE 960 705; attendre 4; capture ejecte		#| LE VOLUME JETE : TOUTES SES FENETRES SE FERMENT
		inserer;                        attendre 2; capture reinsere		#| Ancien EST TOUJOURS SUR LE BUREAU
		dbl_clic 700 300;               attendre 3; capture ancien_rouvert	#| Partant Y EST, FERME
		dbl_clic 300 250;               attendre 3; capture partant_rouvert
		;;
	remettre)									#| LOT 5H : CORBEILLE PLEINE, REMETTRE EN PLACE,
		inserer									#| PRESSE-PAPIERS (VIDE 93, ANCIEN 176, DOSSIERS 260,
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3				#| PARTANT 338)
		tirer 93 100 700 300;           attendre 2				#| Vide POSE SUR LE BUREAU
		tirer 338 100 960 705;          attendre 3; capture corbeille_pleine	#| Partant JETE : LA CORBEILLE EST PLEINE
		clic 700 300;                   attendre 1
		menu $X_FILE $Y_REMETTRE remettre; attendre 2; capture vide_remis	#| Vide RETOURNE DANS LE VOLUME
		dbl_clic $X_CORBEILLE $Y_CORBEILLE; attendre 2; capture corbeille_ouverte	#| LA FENETRE CORBEILLE : Partant
		clic 460 440;                   attendre 1
		menu $X_FILE $Y_REMETTRE remettre_partant; attendre 3; capture partant_remis	#| Partant RETOURNE DANS LE VOLUME ;
		clic 200 250;                   attendre 1				#| LA CORBEILLE EST VIDE
		menu $X_FILE $Y_NEW_FOLDER nouveau; attendre 1			#| UN NOUVEAU DOSSIER, SON NOM SELECTIONNE : COPIER,
		menu $X_EDITION 83 copier;      attendre 1				#| PUIS LE PRESSE-PAPIERS, QUI MONTRE Sans titre
		menu $X_EDITION 172 presse_papiers; attendre 2; capture presse_papiers
		;;
	ferme)										#| LOT 5H : UN DOSSIER OUVERT RANGE DANS UN DOSSIER FERME :
		inserer									#| SA FENETRE SE FERME, SA POSITION EST NOTEE
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3
		tirer 250 70 250 420;           attendre 2				#| LA FENETRE DU VOLUME DESCEND : SES ICONES EN 452
		dbl_clic 338 452;               attendre 2
		tirer 250 70 650 200;           attendre 2; capture partant_deplace	#| LA FENETRE DE Partant DEPLACEE
		clic 400 620;                   attendre 1
		tirer 338 452 176 452;          attendre 3; capture dans_ancien_ferme	#| Partant, OUVERT, LACHE SUR Ancien, FERME
		dbl_clic 176 452;               attendre 2
		dbl_clic 110 126;               attendre 2; capture partant_rouvert	#| ROUVERT LA OU ON L'AVAIT MIS
		;;
	lancements)									#| LOT 6K : SEPT LANCEMENTS DE SUITE (LE SIXIEME D'UNE SESSION
		inserer									#| ECHOUAIT : LES BLOCS PROGRAMME N'ETAIENT JAMAIS RENDUS), PUIS
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3				#| LA TAILLE MEMOIRE D'UN PROGRAMME EN COURS, QUI NE CHANGE PAS
		for N in 1 2 3 4 5 6; do
			dbl_clic 178 100;       attendre 3				#| BONJOUR
			clic 163 100;           attendre 2				#| SA CASE DE FERMETURE : EXIT_TO_SHELL
		done
		capture six_lancements
		dbl_clic 178 100;               attendre 3; capture septieme		#| LE SEPTIEME, QUI RESTE EN COURS
		clic 600 500;                   attendre 2				#| LE BUREAU DEVANT
		clic 178 100;                   attendre 1
		menu $X_FILE $Y_INFO info;      attendre 2
		clic 156 203;                   attendre 1				#| DANS LE CHAMP DE TAILLE, APRES "256"
		for N in 1 2 3; do xdotool key BackSpace; sleep 0.1; done
		taper 320;                      capture taille_tapee
		menu $X_FILE $Y_CLOSE fermer;   attendre 2; capture alerte		#| REFUSEE A LA FERMETURE : LE PROGRAMME EST EN COURS
		xdotool key Return;             attendre 2				#| L'ALERTE LE DIT
		clic 178 100;                   attendre 1
		menu $X_FILE $Y_INFO info2;     attendre 2; capture taille_gardee		#| TOUJOURS 256
		menu $X_FILE $Y_CLOSE fermer2;  attendre 2
		;;
	liste)										#| LOT 5F : STANDARD FILE SUIT LE CATALOGUE CHANGE PAR
		inserer									#| UN AUTRE PROGRAMME (BONJOUR 258, DOSSIERS 340)
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3
		dbl_clic 340 100;               attendre 4				#| L'APPLICATION D'ESSAI, EN BAS A DROITE
		clic 300 250;                   attendre 2				#| LE BUREAU DEVANT
		dbl_clic 258 100;               attendre 4				#| BONJOUR, PUIS SON DIALOGUE OUVRIR : Ancien,
		menu 145 30 ouvrir;             attendre 3; capture dialogue		#| Partant, Vide ; Lettre, Orphelin
		clic 900 600;                   attendre 2				#| Dossiers DEVANT, LE DIALOGUE RESTE OUVERT
		clic 900 600;                   attendre 4; capture liste_relue		#| LE CATALOGUE CHANGE : LA LISTE, DERRIERE, EST RELUE
		clic 700 160;                   attendre 2				#| BONJOUR DEVANT (CLIC SUR LE DIALOGUE)
		dbl_clic 330 202;               attendre 3; capture dans_renomme		#| Renomme : Partant ; Note
		clic 685 406;                   attendre 2				#| ANNULER
		menu 145 84 quitter;            attendre 3
		clic 900 600;                   attendre 2; clic 900 600; attendre 3; capture fin	#| Dossiers SE TERMINE
		;;
	occupe)										#| LOT 5F : ON N'EJECTE PAS LE VOLUME D'UNE APPLICATION
		inserer									#| QUI TOURNE (BONJOUR AUSSI SUR FB)
		inserer_b
		clic $X_DISQUE 155;             attendre 1; taper Archives; clic 600 500; attendre 1	#| FB RENOMME
		dbl_clic $X_DISQUE 135;         attendre 3				#| LA FENETRE D'Archives : BONJOUR EN 98
		dbl_clic 98 100;                attendre 4; capture bonjour		#| BONJOUR LANCE DEPUIS Archives
		clic 60 200;                    attendre 2				#| LE BUREAU DEVANT
		clic $X_DISQUE 135;             attendre 1
		menu $X_CLEANUP $Y_EJECTER ejecter; attendre 2; capture alerte_ejecter	#| "Archives EST UTILISE PAR BONJOUR"
		xdotool key Return;             attendre 2
		tirer $X_DISQUE 135 $X_CORBEILLE $Y_CORBEILLE; attendre 2; capture alerte_corbeille	#| DE MEME VERS LA CORBEILLE
		xdotool key Return;             attendre 2
		clic 490 200;                   attendre 2				#| BONJOUR DEVANT (SA FENETRE, A DROITE D'Archives)
		menu 145 30 ouvrir;             attendre 3
		clic 685 204;                   attendre 3				#| LE NIVEAU BUREAU : Archives EN TETE
		clic 330 202;                   attendre 1; capture ejecter_inactif	#| Archives CHOISI : EJECTER RESTE INACTIF
		clic 685 406;                   attendre 2				#| ANNULER
		menu 145 84 quitter;            attendre 3
		clic $X_DISQUE 135;             attendre 1
		menu $X_CLEANUP $Y_EJECTER ejecter2; attendre 3; capture ejecte		#| BONJOUR FINI : Archives S'EJECTE
		;;
	refus)										#| LOT 5F : UNE APPLICATION REFUSE L'ARRET
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3
		dbl_clic 178 100;               attendre 4; capture bonjour
		clic 60 200;                    attendre 2				#| LE BUREAU DEVANT
		menu $X_CLEANUP $Y_SHUTDOWN eteindre; attendre 3; capture question	#| BONJOUR PASSE DEVANT ET POSE SA QUESTION ; SON FILTRE RETRACE
										#| SA FENETRE PENDANT LE DIALOGUE (LOT 5G)
		attendre 6;                     capture attente				#| LE BUREAU NE PROPOSE PAS DE FORCER : BONJOUR PARLE
		clic 471 288;                   attendre 3; capture refus		#| ANNULER : BONJOUR RESTE, KALINDA NE S'ETEINT PAS
		taper f;                        attendre 1; capture sans_filtre		#| LOT 5G : TOUCHE F, BONJOUR SANS SON FILTRE
		clic 60 200;                    attendre 2
		menu $X_CLEANUP $Y_SHUTDOWN eteindre2; attendre 3; capture question2	#| SA FENETRE ATTEND LA FIN DU DIALOGUE
		clic 377 288								#| OK : BONJOUR FINIT, L'ARRET SE FAIT
		fin 10
		;;
	*)
		echo "SCENARIO INCONNU : $SCENARIO"; exit 2;;
esac

#         PILES DE TOUS LES FILS (SI GDB PEUT S'ATTACHER : VOIR /proc/sys/kernel/yama/ptrace_scope)
ETAT=""
if vivant && command -v gdb >/dev/null; then
	gdb -batch -p $KPID -ex 'set pagination off' -ex 'thread apply all bt 30' > "$SORTIE/piles.txt" 2>&1
	if grep -q 'finalize_global_tasks' "$SORTIE/piles.txt"; then
		ETAT="EXCEPTION NON TRAITEE, LE RUNTIME ATTEND LA FIN DES TACHES (VOIR piles.txt)"
	elif ! grep -q '^Thread' "$SORTIE/piles.txt"; then
		ETAT="PILES NON RELEVEES (GDB N'A PAS PU S'ATTACHER)"
	fi
fi

#         RESUME
{
	echo "SCENARIO     $SCENARIO"
	echo "DATE         $(date '+%d/%m/%Y %H:%M:%S')"
	echo "EXECUTABLE   $(stat -c '%y' "$EXE")"
	if vivant; then echo "KALINDA      VIVANT EN FIN DE SCENARIO"
	else wait $KPID 2>/dev/null; CODE=$?; echo "KALINDA      TERMINE, CODE DE SORTIE $CODE"
		if [ $CODE = 0 ] && command -v python3 >/dev/null; then			#| LOT 6H : UN ARRET PROPRE DOIT LAISSER UN VOLUME COHERENT
			echo "VOLUME       $(python3 "$RACINE/scripts/verifie_volume.py" "$TRAVAIL/FA" | tail -1 | sed "s|$TRAVAIL/||")"
			echo "RESSOURCES   $(python3 "$RACINE/scripts/verifie_ressources.py" "$TRAVAIL/FA" -s | tail -1 | sed "s|$TRAVAIL/||")"	#| LOT 6J : ET DES FICHIERS DE RESSOURCES COHERENTS
		fi
	fi
	[ -n "$ETAT" ]          && echo "ETAT         $ETAT"
	[ -n "${CPU_REPOS:-}" ] && echo "CPU AU REPOS ${CPU_REPOS} %"
	echo "CAPTURES     $NCAPT"
	echo "--- FIN DE console.txt"
	tail -5 "$SORTIE/console.txt"
} > "$SORTIE/resume.txt"
cat "$SORTIE/resume.txt"
echo "SORTIE       $SORTIE"
