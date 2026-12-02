#!/bin/bash
#         ESSAI_X11.SH      BANC D'ESSAI SANS ECRAN POUR systeme_x86_64_X11
#
#         LANCE KALINDA SUR UN ECRAN VIRTUEL XVFB, INSERE UNE COPIE DU VOLUME FA.xz,
#         JOUE UN SCENARIO A LA SOURIS (XDOTOOL) ET ENREGISTRE CAPTURES ET TRACES.
#         LE FICHIER FA DE TRAVAIL N'EST JAMAIS TOUCHE.
#
#         USAGE       scripts/essai_x11.sh [ bureau | menus | ouvrir | double_clic | fenetre | dossier | renommer | volume | position | retaille | defilement | corbeille | arret ]          (DEFAUT : bureau)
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
taper()   { vivant || return; timeout 5 xdotool windowfocus "$WIN" 2>/dev/null; timeout 20 xdotool type --delay 80 "$1"; attendre 0.5; }
tirer()   {                                                             #| tirer X1 Y1 X2 Y2 : GLISSER BOUTON ENFONCE
	vivant || return
	aller $1 $2; xdotool mousedown 1; attendre 0.3
	for P in 1 2 3 4 5 6 7 8; do aller $(( $1 + ($3-$1)*P/8 )) $(( $2 + ($4-$2)*P/8 )); attendre 0.1; done
	attendre 0.3; xdotool mouseup 1; attendre 1
}
appui()   { vivant || return; aller $1 $2; xdotool mousedown 1; attendre $3; xdotool mouseup 1; }	#| appui X Y SECONDES : BOUTON TENU
inserer() { echo "I FA" >&3; attendre 4; }
fin()     {                                                             #| fin SECONDES : ATTENDRE LA FIN DU PROCESSUS
	for N in $(seq 1 $((${1:-5}*5))); do vivant || break; sleep 0.2; done
}
cpu()     { top -b -n 2 -d 2 -p $KPID | awk -v P=$KPID '$1==P {c=$9} END {print c}'; }

#         POSITIONS CONNUES DU BUREAU (RELEVEES LE 02/12/2026)
X_FILE=125;   X_EDITION=175;   X_CLEANUP=240;   X_POMME=92
X_DISQUE=980; Y_DISQUE=72
Y_RESTART=135; Y_SHUTDOWN=155
Y_NEW_FOLDER=30; Y_OPEN=48; Y_CLOSE=66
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
		menu $X_POMME     30  pomme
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
		for N in 1 2 3; do menu $X_FILE $Y_NEW_FOLDER new_folder$N; clic 300 250; done
		tirer 452 322 230 160;          attendre 2; capture reduite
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
	else wait $KPID 2>/dev/null; echo "KALINDA      TERMINE, CODE DE SORTIE $?"; fi
	[ -n "$ETAT" ]          && echo "ETAT         $ETAT"
	[ -n "${CPU_REPOS:-}" ] && echo "CPU AU REPOS ${CPU_REPOS} %"
	echo "CAPTURES     $NCAPT"
	echo "--- FIN DE console.txt"
	tail -5 "$SORTIE/console.txt"
} > "$SORTIE/resume.txt"
cat "$SORTIE/resume.txt"
echo "SORTIE       $SORTIE"
