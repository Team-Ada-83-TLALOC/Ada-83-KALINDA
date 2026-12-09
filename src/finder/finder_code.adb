with TEXT_IO; use TEXT_IO;

with UNCHECKED_CONVERSION, SYSTEM, CALENDAR, IO_EXCEPTIONS;

with TYPES, GLOBALES, MEMORY, KALINDA, ASM_CODE;
use  TYPES, GLOBALES, MEMORY, KALINDA;

with	FLOPPY_DRVR;
with	COPIE_FICHIERS;										--| COPIE D'UN FICHIER OU D'UN DOSSIER (DUPLIQUER)

--======================================================================================================================

		package body		FINDER_CODE			is

--======================================================================================================================
use NOYAU, RESOURCES, DRAW, FONTS, EVENTS, WINDOWS, CONTROLS, MENUS, TEXT_EDIT,
	TOOL_UTILS, FILES, DEVICES;

  FINDER_GLOBS	: GLOBALES.PROG_TASK_GLOBS := (							--| ENREGISTREMENT DE GLOBALES DU FINDER
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
--|		GLOBALES MEMORY
			CUR_ZONE	=> NO_ZONE,							--| POINTEUR DE ZONE DU PROGRAMME
			MEM_SIZE	=> 1024 * 1024,							--| TAILLE DE LA MEMOIRE ALLOUEE AU PROGRAMME
			STK_SIZE	=> 128*1024,							--| UTILE SI L'ON MODIFIE LA PILE POUR SAVOIR SI ELLE A ETE AGRANDIE
			STK_LIMIT	=> SYSTEM.NULL_ADDRESS,						--| UTILISE POUR ANTICIPER LES DEPASSEMENTS DE PILE
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
--|		GLOBALES FILES
			CUR_FOLDER	=> FILES.NO_FOLDER,						--| REPERTOIRE COURANT POUR LES OPERATIONS FICHIER DE LA TACHE
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
--|		GLOBALES DRAW
			THE_PORT	=> null,								--| PORT GRAPHIQUE COURANT DU PROGRAMME
			RAND_SEED => 1,								--| LOT 6D : GRAINE DE RANDOM
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
--|		GLOBALES TEXT_EDIT
			ACTIVE_TE_HDL	=> null,
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
--|		GLOBALES RESOURCES
			RES_GLOBS	=> RESOURCES.DEFAULT_RES_GLOBS,
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - 
--|		GLOBALES NOYAU
			INFOAPPLITACHE	=> 0,							--| INFORMATION ASSOCIEE A LA TACHE (UTILE POUR LE PASSAGE DE PARAMETRES AU DEMARRAGE)
			NEXT_INTERACTABLE	=> NOYAU.NO_TSK,
			VERS_ARRIERE_PLAN	=> FALSE,						--| LOT 5A
			VERS_AVANT_PLAN	=> FALSE,
			ARRET_DEMANDE	=> FALSE,		--| LOT 5B
			FIN_FORCEE	=> FALSE,
			DOCUMENTS_DONNES	=> FALSE,
			BARRE		=> MENUS.NO_MBAR,
			VOL_PROGRAMME	=> FILES.NO_VOLUME,
			EN_DIALOGUE	=> 0,							--| LOT 5F
			DIALOGUES		=> null,							--| LOT 6Q
			MASQUE_EVENEMENTS => KALINDA.EVENTS."-"( KALINDA.EVENTS.EVERY_EVENT, KALINDA.EVENTS.KEY_UP )	--| LOT 6M
			);


  SYSTEM_FILE, DESKTOP_FILE, FINDER_FILE	: FILES.FILE_TYPE;

--|-------------------------------------------------------------------------------------------------

	package			DESKMENUS			is					--| LA BARRE EST CONSTITUEE A L ELABORATION DE CE PAQUETAGE

--|-------------------------------------------------------------------------------------------------
  use MENUS;
  
  type ELT_MENU_BUREAU	is ( NO_MENU0, NO_MENU1, NO_MENU2,
		 	     MENU_FICHIER, MENU_EDITION, MENU_RANGEMENT) ;

  type ELT_MENU_FICHIER	is ( RIEN_FM0, NOUVEAU_DOSSIER, OUVRIR, FERMER,
			     FM_SEPA4, INFO, DUPLIQUER, REMETTRE,					--| LOT 5H : REMETTRE (PUT AWAY)
			     FM_SEPA7, RECHERCHER,
			     FM_SEPA9, FORMAT_IMPRESSION, IMPRIMER);

  type ELT_MENU_EDITION	is ( RIEN_EM0, ANNULER,
			     EM_SEPA2, COUPER, COPIER, COLLER, EFFACER, TOUT_SELECTIONNER,
			     EM_SEPA8, MONTRE_PRESSE_PAPIER );

  type ELT_MENU_RANGEMENT	is ( RIEN_CM0, RANGE_WINDOW, VIDE_CORBEILLE,
			     CM_SEPA3, EJECTER, INITIALISER, CM_SEPA6, REDEMARRER, ETEINDRE );

  M_FICHIER, M_EDITION, M_RANGEMENT	: MENU;								--| LES MENUS DE LA BARRE DU BUREAU
  DESK_MBAR			: MBAR;								--| LA BARRE DES MENUS DU BUREAU

  procedure DISPOSE_ALL_MENUS;									--| LIBERE TOUS LES MENUS

--|-------------------------------------------------------------------------------------------------
end DESKMENUS;			use DESKMENUS;





--======================================================================================================================

	package			ICONS			is

--======================================================================================================================
      
  ICON_DISTANCE		: constant SHORT		:= 60;						--| DISTANCE ENTRE ICONES SUR LE BUREAU
      
  ICONECOURANTE		: TOOL_UTILS.ICON_HDL;
         
  use DRAW;
      
  DESSINORDICONTENT	: constant TOOL_UTILS.ICON_PLANE :=(
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,N,O,O,O,O,N,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,N,O,O,O,O,N,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,N,O,O,O,O,N,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
         (O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
         (O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O)
         );
  DESSINORDITRISTE	: constant TOOL_UTILS.ICON_PLANE :=(
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,N,O,O,O,O,N,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,N,N,N,O,O,O,N,O,O,N,N,N,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,N,O,O,O,O,N,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,N,O,O,O,O,N,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
         (O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
         (O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O)
         );
  MSKORDI	: constant TOOL_UTILS.ICON_PLANE :=(
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O)
         );
  DESSINDSKREQUIS	: constant TOOL_UTILS.ICON_PLANE :=(
         (O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,N,O,O,O),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,O,O,O,O,O,N,O,O),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,N,N,N,O,O,O,O,N,N,N,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O)
         );

  use DRAW, TOOL_UTILS, FILES;
      
  procedure SET_ICON	( DESK_INFO :FINFO; VOL :VOLUME; I :out ICON_HDL; ID :out SHORT );			--| L'ICONE D'UN ELEMENT DU VOLUME VOL (LOT 4C : CELLE
												--| DU Desktop POUR UN TYPE ET UN CREATEUR CONNUS)
  procedure ENREGISTRE_LIASSE ( NOM :STRING; DOSSIER :FOLDER );						--| COPIE LA LIASSE D'UNE APPLICATION ET SES ICONES DANS
												--| LE Desktop DE SON VOLUME, SI CE N'EST DEJA FAIT
  procedure OUBLIE_VOLUME	( VOL :VOLUME );								--| AVANT DE FERMER SON Desktop
  procedure ERASE		( THE_ICON :ICON_HDL; TOP_LEFT :POINT; ERASE_PATTERN :PATTERN );			--| EFFACER UNE ICONE
  function  IS_IN_ICON	( MASK :ICON_PLANE; TOP_LEFT :POINT; THE_POINT :POINT )	return BOOLEAN;		--| TEST DU POINTE DANS UNE ICONE
  procedure BOUNDARY	( OF_ICON :ICON_HDL; BOUNDS_RGN :in out RGN_HDL);					--| FRONTIERE D ICONE
      
  function  IS_FILE_ICON	( ICON_ID :SHORT )					return BOOLEAN;		--| TEST ICONE FICHIER
      
      
--======================================================================================================================
end ICONS;





--======================================================================================================================

		package			LISTS			is

--======================================================================================================================

  use RESOURCES, DRAW, WINDOWS, TEXT_EDIT, FILES;

  type WIN_TYPE			is ( FOLDER_WIN, INFO_WIN, CLIP_WIN );					--| LE BUREAU GERE 3 SORTES DE FENETRES : DOSSIER, INFO, PRESSE PAPIER

  type WIN_INFO			is private;							--| CHAQUE FENETRE GEREE PAR LE BUREAU A UNE INFORMATION PROPRE
  NO_WIN_INFO			: constant WIN_INFO;						--| ABSENCE DE CETTE INFO PROPRE

  type FELT_IDX			is new UBYTE range 1..UBYTE'LAST;					--| INDICE DES FINDER ELEMENTS (MAX  255)

  type FLIST_HDR			is record								--| ENTETE DE LISTE DE GESTION : FINDER LIST
				  MODIFIED		: BOOLEAN;				--| INDICATEUR DE MODIFICATION
				  FOLD			: FOLDER;					--| DOSSIER AUQUEL LES ELEMENTS APPARTIENNENT (COMMUN AU MORCEAUX POUR LE BUREAU (RACINE=1 CORBEILLE=2))
				  EDIT_NAME		: TE_HDL;					--| HDL VERS UN NOM EN EDITION EVENTUEL POUR LA FENETRE
				  ORIG_ELT_IDX		: FELT_IDX;				--| ELEMENT ORIGINE DE LA LISTE (CELUI DONT L'OUVERTURE A DONNE LA LISTE) SITUE DANS LA FLIST POINTEE PAR LE CHAMP NEXT DE LA FLIST PRESENTE
				  DRAW_PORT		: GRAF_PORT;				--| LE PORT GRAPHIQUE DE TRACE DE LA LISTE (PORT DE LA FENETRE DE LA LISTE)
				  BOX			: RECT;					--| RECTANGLE ENGLOBANT TOUTES LES ICONES DE LA FENETRE
				end record;
      
  type FLIST_ELT			is record								--| ELEMENT DE FINDER LIST
				  INFO			: FINFO;					--| INFORMATION FICHIER (FICHIER/DOSSIER)
				  NAME			: FILNAM;					--| NOM DU FICHIER POUR AFFICHAGE
				end record;

		--| ATTENTION !!! : LE CHAMP NEXT EST UTILISE POUR POINTER A UNE LISTE PARENTE QUI COMPLETE LE ORIG_ELT)

  package FLISTS			is new MEMORY.TABLES ( FLIST_HDR, FLIST_ELT, FELT_IDX );			--| TABLES D'ELEMENTS DE FINDER LIST
  subtype FLIST			is FLISTS.HDL;							--| RENOMMAGE PAR COMMODITE

  type FELT_REF			is record								--| REFERENCE A UN ELEMENT DE FINDER LIST
				  LST			: FLIST;					--| LA LISTE LE CONTENANT
				  IDX			: FELT_IDX;				--| SON INDICE DANS LA LISTE
				end record;
      
  function TO_FLIST			is new UNCHECKED_CONVERSION( HDL, FLISTS.HDL );
      
  DESKTOP_LIST, CUR_LIST		: FLIST			:= null;					--| LISTE DU FOND DE BUREAU, COURANTE ACTIVE (FENETRE OU BUREAU)
  TRASH_LIST, CUR_ORIG_LIST		: FLIST			:= null;					--| LISTE DE CORBEILLE, LISTE ORIGINE DE LA LISTE COURANTE
      
            
         
  --PROCEDURE ROUTINEPARCOURS ( EL :FELT_REF );
      
      
					--  OPERATIONS SUR LES LISTES BUREAU

  procedure NEW_WIN_INFO		( WTYPE :WIN_TYPE; FOR_WINDOW :WINDOW );				--| ALLOCATION DE L INFO POUR UNE FENETRE SUIVANT TYPE
  function  INFO			( OF_WINDOW :WINDOW )				return WIN_INFO;	--| REPRENDRE L INFO FENETRE
  procedure DISPOSE			( THE_WIN_INFO :in out WIN_INFO );					--| DETRUIRE L INFO FENETRE
  function  TYPE_OF			( THE_WINDOW :WINDOW )				return WIN_TYPE;	--| RETOURNE LE TYPE DE FENETRE
  function  LIST_OF			( THE_WINDOW :WINDOW )				return FLIST;	--| RETOURNE LA LISTE D UNE FENETRE (N A DE SENS QUE SI TYPE FOLDER_WIN)
  procedure SET_EDIT_OF		( THE_WINDOW :WINDOW; EDITEUR :TE_HDL );				--| AFFECTE UN EDITEUR DE TEXTE A UNE FENETRE
  function  EDIT_OF			( THE_WINDOW :WINDOW )				return TE_HDL;	--| RETOURNE L EDITEUR DE TEXTE DE LA FENETRE
  procedure ACTIVATE_SCROLLERS	( FOR_WINDOW :WINDOW );						--| ACTIVE LES BARRES DE DEROULEMENT
  function  ZONE_ICONES		( PR :RECT )				return RECT;		--| LE PORT_RECT PR SANS LES BARRES DE DEFILEMENT
  function  CADRE_BARRE		( PR :RECT; VERTICALE :BOOLEAN )	return RECT;			--| EMPLACEMENT STANDARD D'UNE BARRE DANS LE PORT_RECT PR

  function  FILE_OSTYPE		( INFO :WIN_INFO )					return OS_TYPE;	--| RETOURNE LE TYPE SYSTEME PRESENT DANS LE WIN_INFO (DU FICHIER DE LA FENETRE TYPE INFO)


		--  CREATION ET DESTRUCTION DE LISTES
      
  procedure DISPOSE			( THE_LIST :in out FLIST );						--| DESTRUCTION DE LA LISTE


		--  OPERATIONS SUR LES LISTES
      
  procedure DO_DRAW			( THE_LIST :FLIST );						--| TRACER TOUS LES ELEMENTS DE LISTE
  procedure INVAL			( THE_LIST :FLIST );						--| INVALIDER TOUS LES ELEMENTS DE LISTE
  procedure ON_LINE			( THE_LIST :FLIST );						--| DECLARER LA LISTE OFF LINE
  procedure OFF_LINE		( THE_LIST :FLIST );						--| DECLARER LA LISTE ON LINE
  procedure CALC_BOX		( OF_LIST :FLIST );							--| CALCULER L ENGLOBANT DE LA LISTE
  procedure OPEN_ELEMENTS		( IN_LIST :FLIST );							--| OUVRIR LES ELEMENTS SELECTIONNES DE LA LISTE
  procedure SELECT_ALL		( IN_LIST :FLIST );							--| SELECTIONNER TOUS LES ELEMENTS DE LA LISTE
  procedure DESELECT_ALL		( IN_LIST :FLIST );							--| DESELECTIONNER TOUS LES ELEMENTS DE LA LISTE
  procedure ADD			( FI :FINFO; NAME :STRING; TO :FLIST; ELT :out FELT_REF );			--| AJOUTER UN ELEMENT A UNE LISTE AVEC NOM ET FINFO
  procedure DRAG			( THELIST :FLIST; START :POINT; LIMIT, EXTINCT :RECT;			--| DEPLACER LES ELEMENTS SELECTIONNES D UNE LISTE
				  AXIS :WINDOWS.CONSTRAINT; LISTRGN :in out RGN_HDL;
				  OFFSETVECT :out POINT; DRAGOK :out BOOLEAN );
  function  CIBLE_DEPOT							return FELT_REF;		--| ELEMENT SUR LEQUEL LE DERNIER TIRAGE A ETE LACHE (LST NUL SI AUCUN)
  function  CORBEILLE_DE		( VOL :VOLUME )				return FOLDER;		--| DOSSIER CORBEILLE D'UN VOLUME (NAME_ERROR S'IL N'EN A PAS)
  function  LISTE_OUVERTE	( EL :FELT_REF )				return FLIST;			--| LISTE DE LA FENETRE OUVERTE SUR UN DOSSIER (null SI FERME)
  function  FENETRE_DU_VOLUME		( VOL :VOLUME )				return WINDOW;			--| LOT 5E : UNE FENETRE DE DOSSIER OUVERTE SUR LE VOLUME VOL
  procedure RELIT_FENETRES;												--| LOT 5E : LES FENETRES OUVERTES SUIVENT LE CATALOGUE CHANGE
															--| PAR UN PROGRAMME (GLOBALES.VERSION_CATALOGUE)
  function  FENETRE_FEUILLE	( W :WINDOW )				return WINDOW;			--| LOT 5G : LA FENETRE FILLE OUVERTE LA PLUS PROFONDE DE W
  function  LISTE_DU_DOSSIER	( FOLD :FOLDER; SAUF :WINDOW := NO_WINDOW )	return FLIST;			--| LOT 5H : LA LISTE DE LA FENETRE OUVERTE SUR FOLD
  procedure REATTACHE		( EL :FELT_REF; VERS :FLIST; NOM :STRING; FI :FINFO;			--| LOT 5G : UN DOSSIER OUVERT DEPLACE PASSE DANS LA LISTE
				  NOUVEL :out FELT_REF );						--| VERS ; SA FENETRE RESTE OUVERTE


		--  OPERATIONS SUR LES ELEMENTS
      
  function  NEW_LOC_IN_LIST		( DL :FLIST; ELT :FELT_IDX; VIS :RECT )			return POINT;	--| TROUVER UNE PLACE DANS LA LISTE
  procedure FIND_ELEMENT		( HIT_POINT :POINT; IN_LIST :FLIST; IN_NAME :out BOOLEAN; FOUND :out FELT_REF );--| TROUVER UN ELEMENT TOUCHE DANS LA LISTE
  procedure NAME_RECT		( OF_ELEMENT :FELT_REF; NAMESTART :out POINT; R :out RECT );		--| CALCULER LE RECT DE NOM D UN ELEMENT
  function  BOUNDARY		( OF_ELEMENT :FELT_REF )				return RGN_HDL;
  procedure DO_DRAW			( THE_ELEMENT :FELT_REF );						--| TRACER UN SEUL ELEMENT
  procedure DO_ERASE		( THE_ELEMENT :FELT_REF );						--| EFFACER UN SEUL ELEMENT
  procedure DO_INVERT		( THE_ELEMENT :FELT_REF );						--| INVERSER UN SEUL ELEMENT
  procedure DO_SELECT		( THE_ELEMENT :FELT_REF );						--| SELECTIONNER UN SEUL ELEMENT (L INVERSE)
  procedure DESELECT		( THE_ELEMENT :FELT_REF );						--| DESELECTIONNER UN SEUL ELEMENT (REDESSINE NORMAL)
  procedure SHOW_OPENED		( THE_ELEMENT :FELT_REF );						--| MONTRER OUVERT (GRISEE)
  procedure SHOW_CLOSED		( THE_ELEMENT :FELT_REF );						--| MONTRER FERME (NORMALE)
  procedure SET_MODIFIED		( THE_ELEMENT :FELT_REF );						--| INDIQUER MODIFIE
      
					--  INFORMATIONS
      
  procedure DRAW_INFO_CONTENT		( FOR_WINDOW :WINDOW );
  procedure INFO_FERMEE		( FOR_WINDOW :WINDOW );						--| LA FENETRE INFORMATION SE FERME : REARMER SON ELEMENT
  procedure ENREGISTRE_MEMOIRE	( FOR_WINDOW :WINDOW );						--| ET SI C'EST UNE APPLICATION, SA TAILLE MEMOIRE (LOT 4C)
  procedure DO_LIRE_INFOS;


					--  GESTION DES APPLICATIONS
      
 -- PROCEDURE INSTALL_EXE;

--|---------------------------------------------------------------------------------------------------------------------

pragma PAGE;
private
--|.....................................................................................................................

--|				LISTS		PRIVATE

--|.....................................................................................................................
      
  type WIN_INFO_REC (WTYPE :WIN_TYPE := INFO_WIN )	is record
				case WTYPE is
				when FOLDER_WIN =>
				  LIST_OF_WINDOW		: FLIST;					--| LA LISTE DES ELEMENTS CONTENUS DANS LE DOSSIER
				when INFO_WIN =>
				  FI			: FINFO;					--| L INFO DU SYSTEME FICHIER
				  HEAP_SIZE_TEXT		: TE_HDL;					--| EDITEUR POUR TAILLE TAS
				  ORIGIN_LIST		: FLIST;					--| LA LISTE DANS LAQUELLE EST L'ELEMENT DONT LA FENETRE INFORMATION EST LA VUE
				  INFO_ORIGIN_INDEX		: FELT_IDX;				--| LE NUMERO DE RANG DE CET ELEMENT VISIONNE DANS LA LISTE
				  CHN_NOM			: STRING(1..32);				--| CHAINE DU NOM DE L'ELEMENT PAR EX : 'ESSAI.P'
				  CHN_TYPE		: STRING(1..64);				--| CHAINE DU TYPE DE L'ELEMENT PAR EX : 'DOCUMENT PROGRAMMEUR'
				  CHN_TAILLES		: STRING(1..64);				--| CHAINE DES TAILLES DE L'ELEMENT
				  CHN_LIEU		: STRING(1..64);				--| CHAINE DU LIEU : VOLUME, DOSSIER
				  CHN_TAILLE_TAS_SOUHAITE	: STRING(1..32);				--| CHAINE DE L'ESPACE MEMOIRE SOUHAITE POUR UNE APPLICATION
				  CHN_TAILLE_TAS_MIN	: STRING(1..32);				--| CHAINE DE L'ESPACE MEMOIRE MINIMAL POUR UNE APPLICATION
				  DATE_CREAT, DATEMODIF	: CALENDAR.TIME;				--| DATES CARACTERISTIQUES
				when CLIP_WIN =>
				  CLIP_TE_HDL		: TE_HDL;					--| EDITEUR DE LA FENETRE PRESSE PAPIER
				end case;
				end record;
            
  package WINFOS			is new MEMORY.HANDLES ( WIN_INFO_REC );					--| INFOS FENETRE DANS UN BLOC MOBILE
  type WIN_INFO			is new WINFOS.HDL;							--| TYPE POUR LE PRIVE EXTERIEUR
  NO_WIN_INFO			: constant WIN_INFO		:= null;					--| CONSTANTE POUR PAS DE WIN_INFO
      
      
  DROPELT				: FELT_REF		:= (null, 1);				--| ELEMENT DANS LEQUEL ON DROPPE (DONNE AUSSI LA SECTION ET LA LISTE VIA LE PARLIST)
  DROP_LIST			: FLIST;								--| LISTE DU DROP
  APPL_OSTYPE			: OS_TYPE			:= ('A','P','P','L');			--| TYPE SYSTEME POUR APPLI
      
--======================================================================================================================
end	LISTS;			use LISTS, LISTS.FLISTS;




  TRASH_STR			: constant STRING		:= "Corbeille";
  FEN_CLIP			: WINDOW			:= NO_WINDOW;				--| FENETRE PRESSE-PAPIER
  ARROW				: DRAW.CURS_HDL;							--| CURSEUR FLECHE POUR LE COMMUTER (SERA POSITIONNE PAR FINDER A L'INITIALISATION)
  ARROW_ON			: BOOLEAN			:= TRUE;					--| INDICATEUR DU TYPE DE CURSEUR (FLECHE AU DEPART)
  use TEXT_EDIT;
  
--======================================================================================================================

		package			EDIT_CMDS			is				--| TRAITEMENT DES COMMANDES D EDITION

--======================================================================================================================

  use TEXT_EDIT;
  
  type GENRE_EDITEUR_BUREAU	is ( EDITEUR_INFO, EDITEUR_NOM_LISTE );

  ELT_EN_EDITION		: FELT_REF;
  GENRE_D_ACTIVE_TE_HDL	: GENRE_EDITEUR_BUREAU;

  procedure POSITIONNE_LE_MENU_EDITION;									--| REGLE LES POSSIBILITES DU MENU EDITION EN FONCTION DES SELECTIONS
  procedure TRAITE_CMD_ANNULER;
  procedure TRAITE_CMD_COUPER;
  procedure TRAITE_CMD_COPIER;
  procedure TRAITE_CMD_COLLER;
  procedure TRAITE_CMD_EFFACER;
  procedure TRAITE_CMD_TOUT_SELECTIONNER;
  procedure TRAITE_CMD_MONTRE_PRESSE_PAPIER;

  procedure ACTIVER_EDITION_NOM_ELEMENT		( EL :FELT_REF );						--| ACTIVER L EDITION D UN NOM D ELEMENT
  procedure SUIVI_ELEMENT_NAME_EDIT		( CAR :CHAR );						--| SUIVI DE CETTE EDITION
  procedure FIN_EDITION_NOM;										--| FIN DE L EDITION
      
--======================================================================================================================
end EDIT_CMDS;		use EDIT_CMDS;





  use DRAW, EVENTS, WINDOWS, MENUS, FILES;

  BOOT_VOL			: VOLUME			:= NO_VOLUME;
  CORBEILLE_PLEINE		: BOOLEAN			:= FALSE;						--| LOT 5H : UNE CORBEILLE DE VOLUME N'EST PAS VIDE
  VOLUMES_DU_BUREAU		: array( FELT_IDX ) of VOLUME	:= ( others => NO_VOLUME );				--| LE VOLUME DE CHAQUE ELEMENT DU BUREAU (VOLNAMED CONFONDAIT
												--| DEUX DISQUES DE MEME NOM : "SANS TITRE" ET "SANS TITRE")
  PERIPHERIQUES	: array( VOLUME ) of PERIPHERAL	:= ( others => NO_PERIPHERAL );			--| LE LECTEUR DE CHAQUE VOLUME MONTE (POUR INITIALIZE)
  DESKTOPS			: array( VOLUME ) of FILES.FILE_TYPE;					--| FICHIER RESSOURCES "Desktop" OUVERT SUR CHAQUE VOLUME MONTE
												--| (A FERMER AVANT D'EJECTER LE VOLUME)

  procedure EXEC_FERMETURE	( F :in out WINDOW; DIRECT :BOOLEAN;						--| DECLAREE ICI POUR MOVES (EJECTION : FERMER LES FENETRES
				  INIT_LOC :POINT := (0,0) );						--| DU VOLUME)
  function  EJECTION_PERMISE	( VOL :VOLUME )			return BOOLEAN;				--| LOT 5F : FAUX, APRES UNE ALERTE, SI UNE APPLICATION
												--| QUI TOURNE A SON FICHIER SUR VOL (POUR MOVES ET CLEANUP_CMDS)
  DIR_SANS_TITRE_STR		: constant STRING		:= "Sans titre";
  MUPTIME				: CALENDAR.TIME;
  MUPLOC				: POINT;

  ARRET_EN_ATTENTE		: BOOLEAN		:= FALSE;							--| LOT 5B : ETEINDRE ATTEND LA FIN DES PROGRAMMES,
  DEBUT_ATTENTE			: CALENDAR.TIME;								--| A QUI LA FIN EST DEMANDEE DEPUIS DEBUT_ATTENTE
  ATTENTE_ARRET			: constant DURATION	:= 5.0;
  ARRET_DE			: NOYAU.TSK		:= NOYAU.NO_TSK;				--| LOT 5F : LE PROGRAMME A QUI LA FIN EST DEMANDEE
  LANCEMENT_DEMANDE		: BOOLEAN		:= FALSE;							--| UNE APPLICATION A ETE OUVERTE (LISTS) : ELLE EST LANCEE
  NOM_A_LANCER			: FILNAM;								--| APRES LE TRAITEMENT DE L'EVENEMENT, HORS DES LISTES
  DOSSIER_A_LANCER		: FOLDER;									--| (QUI PEUVENT ETRE DEPLACEES)
  CREATEUR_A_LANCER		: OS_TYPE;								--| LE CREATEUR DES DOCUMENTS OUVERTS AVEC ELLE
  DOCUMENTS_A_OUVRIR		: SEGMENT_LOADER.APP_FILE_LIST( 1 .. 16 );				--| (LOT 4B)
  NB_DOCUMENTS			: NATURAL		:= 0;
  DOCUMENT_ORPHELIN		: BOOLEAN		:= FALSE;							--| UN DOCUMENT DONT LE CREATEUR EST INTROUVABLE :
  NOM_ORPHELIN			: FILNAM;								--| ALERTE APRES LE TRAITEMENT DE L'EVENEMENT
  TAILLE_REFUSEE		: BOOLEAN		:= FALSE;							--| LOT 6K : LA TAILLE MEMOIRE D'UNE APPLICATION QUI TOURNE
  NOM_REFUSE			: FILNAM;								--| N'A PAS ETE CHANGEE : ALERTE APRES L'EVENEMENT
  MESSAGE_A_TRANSMETTRE		: SEGMENT_LOADER.APP_MESSAGE	:= SEGMENT_LOADER.APP_OPEN;			--| APP_PRINT POUR IMPRIMER (LOT 4C)


	function			EST_VOLUME		( EL :FELT_REF )
							return BOOLEAN
is												--| UN ELEMENT DU BUREAU QUI EST UN VOLUME (SON DOSSIER RACINE) ;
begin												--| LA CORBEILLE DU BUREAU A AUSSI IFOL = 1
  return EL.LST = DESKTOP_LIST
         and then EL.LST.all.all.T( EL.IDX ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID
         and then EL.LST.all.all.T( EL.IDX ).INFO.ELTYP = FOLDER_ELT
         and then EL.LST.all.all.T( EL.IDX ).INFO.IFOL = 1;
end	EST_VOLUME;


	function			DOSSIER_DE		( EL :FELT_REF )
							return FOLDER
is												--| LE DOSSIER QUI CONTIENT L'ELEMENT : CELUI DE SA LISTE ; POUR UN
begin												--| ELEMENT POSE SUR LE BUREAU, LA RACINE DE SON VOLUME ; NO_FOLDER
  if EL.LST /= DESKTOP_LIST then									--| POUR UN VOLUME ET POUR LA CORBEILLE DU BUREAU
    return EL.LST.all.all.E.FOLD;
  elsif EST_VOLUME( EL ) or else VOLUMES_DU_BUREAU( EL.IDX ) = NO_VOLUME then
    return NO_FOLDER;
  end if;
  return ROOT_FOLDER( VOLUMES_DU_BUREAU( EL.IDX ) );
end	DOSSIER_DE;


	procedure			TROUVE_CREATEUR		( CREATEUR	:OS_TYPE;			--| CHERCHE L'APPLICATION DE SIGNATURE CREATEUR : DANS LE
							  PRES_DE	:FOLDER;				--| VOLUME DU DOSSIER PRES_DE, PUIS DANS LES AUTRES VOLUMES
							  TROUVE	:out BOOLEAN;			--| EN LIGNE ; CORBEILLES EXCLUES. LE FINDER D'ORIGINE
							  NOM		:out FILNAM;		--| LISAIT LE FICHIER Desktop DE CHAQUE VOLUME (LISTE
							  DOSSIER	:out FOLDER )			--| 'APPL') ; ICI LE CATALOGUE EST PARCOURU (DISQUETTES)
is
  T		: BOOLEAN		:= FALSE;								--| LES PARAMETRES out NE SONT PAS LISIBLES EN ADA 83
  N		: FILNAM;
  D		: FOLDER;
  PREMIER	: VOLUME		:= NO_VOLUME;
  V		: VOLUME;

  procedure CHERCHE ( F :FOLDER; PROFONDEUR :NATURAL ) is
    I		: POSITIVE		:= 1;
    CI		: CATINFO;
  begin
    while not T loop
      begin
        CI := GET_CAT_INFO( ":", F, I );
      exception
        when IO_EXCEPTIONS.END_ERROR => return;
      end;
      declare
        NOM_EL	: constant STRING	:= CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
      begin
        if CI.ELTTYPE = FOLDER_ELT then
          if CI.IFOL /= 2 and PROFONDEUR < 16 then							--| PAS LA CORBEILLE
            CHERCHE( ACCESS_FOLDER( ":" & NOM_EL, F ), PROFONDEUR + 1 );
          end if;
        elsif NOM_EL'LENGTH > 0 and then NOM_EL( NOM_EL'FIRST ) /= '#' then					--| PAS LES PARTIES RESSOURCES
          declare
            FI	: FINFO;
          begin
            GET_F_INFO( ":" & NOM_EL, F, FI );
            if FI.ELTYP = FILE_ELT and then FI.FILETYPE = "APPL" and then FI.CREATOR = CREATEUR then
              T := TRUE; N := CI.NAME; D := F;
              ICONS.ENREGISTRE_LIASSE( NOM_EL, F );						--| SA LIASSE DANS LE Desktop DE SON VOLUME (LOT 4C)
            end if;
          end;
        end if;
      end;
      I := I + 1;
    end loop;
  end CHERCHE;

  procedure CHERCHE_VOLUME ( VOL :VOLUME ) is
  begin
    if not T and then not GET_VOL_INFO( VOL ).FLAGS( IS_OFFLINE ) then
      CHERCHE( ROOT_FOLDER( VOL ), 0 );
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;			--| VOLUME ILLISIBLE : LE SUIVANT
  end CHERCHE_VOLUME;

begin
  if PRES_DE /= NO_FOLDER then
    PREMIER := PARVOL( PRES_DE );
    CHERCHE_VOLUME( PREMIER );
  end if;
  V := FIRST_VOLUME;
  while not T and V /= NO_VOLUME loop
    if V /= PREMIER then
      CHERCHE_VOLUME( V );
    end if;
    V := NEXT_VOL( V );
  end loop;
  TROUVE := T; NOM := N; DOSSIER := D;
end	TROUVE_CREATEUR;


--______________________________________________________________________________________________________________________

	procedure			IMPRIME_ELEMENTS	( IN_LIST :FLIST )				--| IMPRIMER (LOT 4C) : LES DOCUMENTS SELECTIONNES
												--| PARTENT VERS L'APPLICATION DU PREMIER, AVEC LE
is												--| MESSAGE APP_PRINT ; CEUX D'UN AUTRE CREATEUR, LES
begin												--| APPLICATIONS ET LES DOSSIERS SONT LAISSES. LE
  if IN_LIST = null then									--| LANCEMENT A LIEU APRES L'EVENEMENT, COMME POUR
    return;										--| UN DOUBLE-CLIC
  end if;
  NB_DOCUMENTS := 0;
  for N in IN_LIST.all.all.T'RANGE loop
    declare
      FI		: constant FINFO	:= IN_LIST.all.all.T( N ).INFO;				--| COPIE : TROUVE_CREATEUR PEUT DEPLACER LA LISTE
    begin
      if FI.FLAGS( SELECTED ) and then not FI.FLAGS( INVISIBLE )
         and then FI.ELTYP = FILE_ELT and then FI.FILETYPE /= "APPL" then
        declare
          ICI		: constant FOLDER			:= DOSSIER_DE( ( IN_LIST, N ) );
          CE_FICHIER	: constant SEGMENT_LOADER.APP_FILE	:= ( ICI, FI.FILETYPE, IN_LIST.all.all.T( N ).NAME );
          TROUVE	: BOOLEAN;
          NOM_APPLI	: FILNAM;
          DOSSIER_APPLI	: FOLDER;
        begin
          if NB_DOCUMENTS = 0 then
            TROUVE_CREATEUR( FI.CREATOR, ICI, TROUVE, NOM_APPLI, DOSSIER_APPLI );
            if TROUVE then
              NOM_A_LANCER      := NOM_APPLI;
              DOSSIER_A_LANCER  := DOSSIER_APPLI;
              CREATEUR_A_LANCER := FI.CREATOR;
              NB_DOCUMENTS      := 1;
              DOCUMENTS_A_OUVRIR( 1 ) := CE_FICHIER;
            elsif not DOCUMENT_ORPHELIN then
              DOCUMENT_ORPHELIN := TRUE;
              NOM_ORPHELIN      := CE_FICHIER.F_NAME;
            end if;
          elsif FI.CREATOR = CREATEUR_A_LANCER and NB_DOCUMENTS < DOCUMENTS_A_OUVRIR'LAST then
            NB_DOCUMENTS := NB_DOCUMENTS + 1;
            DOCUMENTS_A_OUVRIR( NB_DOCUMENTS ) := CE_FICHIER;
          end if;
        end;
      end if;
    end;
  end loop;
  if NB_DOCUMENTS > 0 then
    MESSAGE_A_TRANSMETTRE := SEGMENT_LOADER.APP_PRINT;
    LANCEMENT_DEMANDE     := TRUE;
  end if;
end	IMPRIME_ELEMENTS;


--______________________________________________________________________________________________________________________

	procedure				POST_MOUNT			( VOL :VOLUME )
is

  T			: FLISTS.TABLE_ELEMENTS renames DESKTOP_LIST.all.all.T;				--| POINTER LA PREMIERE PARTIE BUREAU
  SYSTEM_PATH_STR		: constant STRING		:= "System";
  FINDER_PATH_STR		: constant STRING		:= "Finder";
  DESKTOP_STR		: constant STRING		:= "Desktop";
  RGNELT			: RGN_HDL;
  ELT_IDX			: FELT_IDX		:= DESKTOP_LIST.all.all.T'LAST;
  REMONTE		: BOOLEAN			:= FALSE;							--| VOLUME EJECTE QUE L'ON REINSERE (SON ICONE EST GRISEE)
begin

  if BOOT_VOL = NO_VOLUME then BOOT_VOL := VOL; GLOBALES.VOLUME_DE_DEMARRAGE := VOL; end if;							--| LE PREMIER VOLUME MONTE EST CELUI DE DEMARRAGE (LE TEST DE
												--| NEXT_VOL DEPENDAIT DE L'ORDRE DE LA LISTE DES VOLUMES)

  CHERCHE_HORS_LIGNE:										--| UN VOLUME EJECTE GARDE SON ELEMENT DU BUREAU, GRISE, ET SON
  for N in DESKTOP_LIST.all.all.T'RANGE loop								--| NUMERO DE VOLUME : MOUNT REND LE MEME A SA REINSERTION
    if VOLUMES_DU_BUREAU( N ) = VOL and then EST_VOLUME( (DESKTOP_LIST, N) )
       and then DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( IS_OFF_LINE )						--| L'ELEMENT DU VOLUME (PAS UN DE SES ELEMENTS POSES SUR LE
       and then not DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) then					--| BUREAU)
      ELT_IDX := N;
      REMONTE := TRUE;
      exit;
    end if;
  end loop CHERCHE_HORS_LIGNE;

  if REMONTE then
    DESKTOP_LIST.all.all.T( ELT_IDX ).INFO.FLAGS( IS_OFF_LINE ) := FALSE;					--| L'ICONE REPREND SON ASPECT (C'ETAIT ON_LINE DE TOUTE LA LISTE,
  else												--| ET LA REOUVERTURE DES FICHIERS System ET Finder)
    NEW_MOUNT_PLACE_ICON:
    declare
      NEW_SIZE	: NATURAL	:= FLISTS.GET_HANDLE_SIZE( DESKTOP_LIST ) + 1;					--| LA LISTE BUREAU VA AUGMENTER D'UNE UNITE
    begin
      FLISTS.SET_HANDLE_SIZE( DESKTOP_LIST, NEW_SIZE );							--| AJOUTER UNE PLACE DANS LA LISTE BUREAU POUR LE NOUVEL ELEMENT
      declare
        T	: FLISTS.TABLE_ELEMENTS	renames DESKTOP_LIST.all.all.T;					--| ACCEDER A LA TABLE DES ELEMENTS DE LISTE
        FLE	: FLIST_ELT		renames T( T'LAST );					--| LE DERNIER EST CELUI AJOUTE
      begin
        NAME_OF_VOL( VOL, FLE.NAME );									--| RECOPIER LE NOM DU VOLUME MONTE DANS L'ELEMENT
        GET_F_INFO( ":", ROOT_FOLDER( VOL ), FLE.INFO );							--| ALLER CHERCHER L'INFORMATION DU DOSSIER RACINE
        FLE.INFO.WIN := NO_WINDOW;									--| PAS DE FENETRE OUVERTE INITIALEMENT
        FLE.INFO.ICON_LOCUS := NEW_LOC_IN_LIST( DESKTOP_LIST, FELT_IDX( NEW_SIZE ),				--| CHOISIR UN NOUVEL EMPLACEMENT POUR L'ICONE
                                                GET_W_MGR_PORT.all.all.O.PORT_RECT );
        ELT_IDX := T'LAST;
      end;
    end NEW_MOUNT_PLACE_ICON;
  end if;
  VOLUMES_DU_BUREAU( ELT_IDX ) := VOL;									--| L'ELEMENT DESIGNE LE VOLUME

  POSES_SUR_LE_BUREAU:										--| LES ELEMENTS DU VOLUME POSES SUR LE BUREAU : REMIS EN LIGNE
  declare												--| AU REMONTAGE ; LUS DANS LA RACINE (MARQUE ON_DESK) AU MONTAGE
    SAVE_PORT	: constant GRAF_PORT	:= GET_PORT;
    RACINE	: constant FOLDER		:= ROOT_FOLDER( VOL );
    I		: POSITIVE		:= 1;

    procedure INVALIDE ( N :FELT_IDX ) is
      RGN		: RGN_HDL			:= LISTS.BOUNDARY( (DESKTOP_LIST, N) );
    begin
      OFFSET_RGN( RGN, DESKTOP_LIST.all.all.T( N ).INFO.ICON_LOCUS );
      INVAL_RGN( RGN );
      DISPOSE_RGN( RGN );
    end INVALIDE;

  begin
    SET_PORT( GET_W_MGR_PORT );
    if REMONTE then
      for N in DESKTOP_LIST.all.all.T'RANGE loop
        if VOLUMES_DU_BUREAU( N ) = VOL and then DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( IS_OFF_LINE ) then
          DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( IS_OFF_LINE ) := FALSE;
          INVALIDE( N );
        end if;
      end loop;
    else
      loop
        declare
          CI	: CATINFO;
          F	: FINFOFLAGS;
        begin
          begin
            CI := GET_CAT_INFO( ":", RACINE, I );
          exception
            when IO_EXCEPTIONS.END_ERROR => exit;
          end;
          if CI.ELTTYPE = FOLDER_ELT then F := CI.FOL_ATTRIBS; else F := CI.FIL_ATTRIBS; end if;
          if F( ON_DESK ) and then not F( INVISIBLE )							--| LA CORBEILLE (IFOL = 2) EST AUSSI ON_DESK
             and then not ( CI.ELTTYPE = FOLDER_ELT and then CI.IFOL = 2 ) then
            declare
              NOM	: constant STRING		:= CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
              FI	: FINFO;
              NOUVEL	: FELT_REF;
            begin
              GET_F_INFO( ":" & NOM, RACINE, FI );
              FI.FLAGS( SELECTED )      := FALSE;								--| AUCUN INDICATEUR PASSAGER
              FI.FLAGS( OPENED )        := FALSE;
              FI.FLAGS( MOUSE_IS_OVER ) := FALSE;
              FI.FLAGS( INFO_OPEN )     := FALSE;
              FI.FLAGS( IS_OFF_LINE )   := FALSE;
              if FI.ELTYP = FOLDER_ELT then
                FI.WIN := NO_WINDOW;
              end if;
              LISTS.ADD( FI, NOM, DESKTOP_LIST, NOUVEL );
              VOLUMES_DU_BUREAU( NOUVEL.IDX ) := VOL;
              INVALIDE( NOUVEL.IDX );
            end;
          end if;
        end;
        I := I + 1;
      end loop;
    end if;
    SET_PORT( SAVE_PORT );
  end POSES_SUR_LE_BUREAU;
  RGNELT := LISTS.BOUNDARY( (DESKTOP_LIST, ELT_IDX) );							--| LA REGION DE L'ICONE, POUR L'INVALIDATION DE MISE A JOUR
  OFFSET_RGN( RGNELT, DESKTOP_LIST.all.all.T( ELT_IDX ).INFO.ICON_LOCUS );

  OPEN_DESKTOP:											--| LE FICHIER RESSOURCES Desktop DU VOLUME, NOTE DANS DESKTOPS
  declare												--| POUR ETRE FERME A L'EJECTION ; IL EST REOUVERT AU REMONTAGE
    RF		: FILES.FILE_TYPE;
  begin
    begin
      RESOURCES.OPEN_RES_FILE( RF, DESKTOP_STR, ROOT_FOLDER( VOL ) );
    exception
      when IO_EXCEPTIONS.NAME_ERROR =>									--| LE FICHIER N'EXISTE PAS : LE CREER, INVISIBLE
        RESOURCES.CREATE_RES_FILE( DESKTOP_STR, ROOT_FOLDER( VOL ) );
        declare
          FI	: FINFO;
        begin
          GET_F_INFO( '#' & DESKTOP_STR, ROOT_FOLDER( VOL ), FI );
          FI.FLAGS( INVISIBLE ) := TRUE;
          SET_F_INFO( '#' & DESKTOP_STR, ROOT_FOLDER( VOL ), FI );
        end;
        FILES.FLUSH_VOL( VOL );									--| ECRIRE LE VOLUME POUR EVITER DE VOIR APPARAITRE L'ELEMENT
        RESOURCES.OPEN_RES_FILE( RF, DESKTOP_STR, ROOT_FOLDER( VOL ) );
    end;
    DESKTOPS( VOL ) := RF;
  end OPEN_DESKTOP;
         
  declare
    SAVE_PORT		: GRAF_PORT	:= GET_PORT;						--| CONSERVER LE PORT ACTUEL
  begin
    SET_PORT    ( GET_W_MGR_PORT );									--| ET PASSER AU PORT DU WINDOWS MANAGER
    DESELECT_ALL( DESKTOP_LIST );									--| TOUT DESELECTIONNER SUR LE BUREAU
    if CUR_LIST /= DESKTOP_LIST then DESELECT_ALL( CUR_LIST ); end if;					--| SI UNE AUTRE LISTE EST COURANTE, TOUT DESELECTIONNER DANS CETTE EVENTUELLE LISTE

    DESKTOP_LIST.all.all.T( ELT_IDX ).INFO.FLAGS( SELECTED ) := TRUE;						--| MENTIONNER COMME SELECTIONNE L'ELEMENT MONTE (OU REMONTE)
    INVAL_RGN  ( RGNELT );										--| INVALIDER LA REGION DE L'ELEMENT
    DISPOSE_RGN( RGNELT );										--| LIBERER LA REGION DE L'ICONE
    SET_PORT   ( SAVE_PORT );										--| REVENIR AU PORT COURANT
    ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( EJECTER ) );						--| AUTORISER L'EJECTION DU VOLUME JUSTE MONTE
    ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );						--| ON PEUT REOUVRIR L'ORIGINE
    ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( INFO ) );							--| ET EN LIRE LES INFORMATIONS (IL EST DEJA SELECTIONNE : LE
												--| CLIC SUR SON ICONE NE PASSE PAS PAR DO_SELECT)
    if VOL /= BOOT_VOL then ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( INITIALISER ) );  end if;		--| AUTORISER LE FORMATTAGE POUR UN VOLUME AUTRE QUE CELUI DE DEMARRAGE
    begin												--| UNE CORBEILLE NON VIDE SUR LE VOLUME MONTE : ON PEUT LA VIDER
      declare
        CI	: CATINFO	:= GET_CAT_INFO( ":", CORBEILLE_DE( VOL ), 1 );
      begin
        ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( VIDE_CORBEILLE ) );
      end;
    exception
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => null;
    end;

  end;

end	POST_MOUNT;





--======================================================================================================================

		package			MOVES			is

--======================================================================================================================
      
  procedure EJECT_THROW_VOLUME	( VOL :FILES.VOLUME; EJECT, UNMOUNT :BOOLEAN );
  procedure DEPLACE_ELEMENTS		( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT;				--| LOT 5H : A_L_ORIGINE, REMETTRE (PUT AWAY) LES
					  A_L_ORIGINE :BOOLEAN := FALSE );				--| ELEMENTS SELECTIONNES DANS LEUR DOSSIER D'ORIGINE
  procedure SUIT_CORBEILLE;										--| LOT 5H : L'ICONE DE LA CORBEILLE, VIDE OU PLEINE
  procedure DUPLIQUE_ELEMENTS;									--| COPIER LES ELEMENTS SELECTIONNES DANS LEUR DOSSIER
  procedure UPDATE_VOL_LIST		( DL :FLIST );							--| ENREGISTRER LES LIEUX ET ICONES MODIFIES D'UNE LISTE
  procedure RANGE_FENETRE		( F :WINDOW );							--| RANGER (CLEAN UP) UNE FENETRE DOSSIER
      
--======================================================================================================================
end MOVES;





--======================================================================================================================

		package			CLEANUP_CMDS		is

--======================================================================================================================
      
  procedure TRAITE_CMD_RANGER;
  procedure TRAITE_CMD_VIDE_CORBEILLE;
  procedure TRAITE_CMD_EJECTER;
  procedure TRAITE_CMD_INITIALISER;
  procedure TRAITE_CMD_REDEMARRER;
  procedure TRAITE_CMD_ETEINDRE;
     
--======================================================================================================================
end CLEANUP_CMDS;		use CLEANUP_CMDS;


package body DESKMENUS	is separate;
package body ICONS		is separate;
package body LISTS		is separate;
package body EDIT_CMDS	is separate;
package body MOVES		is separate;
package body CLEANUP_CMDS	is separate;
   
   
   

   
--______________________________________________________________________________________________________________________

	procedure				CREE_NOUVEAU_DOSSIER			is

  use FILES;
  ACTIVE_TE_HDL		: TE_HDL		renames FINDER_GLOBS.ACTIVE_TE_HDL;
  SAVE_PORT		: GRAF_PORT	:= GET_PORT;
  IN_FOLD			: FOLDER		:= CUR_LIST.all.all.E.FOLD;

  function NOM_NUMERO ( N :POSITIVE ) return STRING is							--| "Sans titre", PUIS "Sans titre 2", "Sans titre 3" ...
  begin
    if N = 1 then return DIR_SANS_TITRE_STR;
    else return DIR_SANS_TITRE_STR & POSITIVE'IMAGE( N );
    end if;
  end NOM_NUMERO;

  function CREATION_INITIALE return STRING is								--| CREE LE DOSSIER SOUS LE PREMIER NOM LIBRE ET REND CE NOM
    N		: POSITIVE	:= 1;
  begin
    loop
      begin
        FILES.CREATE( ':' & NOM_NUMERO( N ) & ':', IN_FOLD );						--| ":NOM:" DOSSIER RELATIF ("NOM:" SERAIT UN VOLUME)
        return NOM_NUMERO( N );
      exception
        when IO_EXCEPTIONS.USE_ERROR => N := N + 1;							--| NOM DEJA PRIS : INDICE DE POSTFIXATION AUGMENTE
      end;
    end loop;
  end CREATION_INITIALE;

begin
  SET_PORT( CUR_LIST.all.all.E.DRAW_PORT );
  DESELECT_ALL( CUR_LIST );										--| S'IL Y A DES SELECTIONS DANS LA LISTE COURANTE ON ENLEVE TOUT

  declare
    use CALENDAR, FILES;
    NOM			: constant STRING	:= CREATION_INITIALE;					--| ON CREE UN DOSSIER "Sans titre NN"
    LE			: FELT_REF;
    FI			: FINFO;
  begin
    GET_F_INFO( NOM, IN_FOLD, FI );
    FI.ICON_ID := TOOL_UTILS.FOLDER_ICON_ID;								--| ID D'ICONE REPERTOIR DANS LE FINFO
    ADD( FI, NOM, CUR_LIST, LE );									--| AJOUTER L'ELEMENT A LA LISTE DES ELEMENTS EN COURS (OBTENIR UNE REF)
    declare											--| OBTENIR UN LIEU POUR CETTE NOUVELLE REF
      PORT		: GRAF_PORT	renames CUR_LIST.all.all.E.DRAW_PORT;
      ICN_LOC		: POINT		:= NEW_LOC_IN_LIST( CUR_LIST, LE.IDX, PORT.all.all.O.PORT_RECT );
    begin
      FI.ICON_LOCUS := ICN_LOC;									--| NOUVEAU LIEU DANS LE FINFO POUR LE SYSTEME DE FICHIERS
      CUR_LIST.all.all.T( LE.IDX ).INFO.ICON_LOCUS := ICN_LOC;						--| ET DANS LE FINFO DE LISTE
    end;
    SET_F_INFO( NOM, IN_FOLD, FI );									--| METTRE LE FINFO DU SYSTEME FICHIER
    CALC_BOX ( CUR_LIST );										--| RECALCULER L'ENGLOBANT DE LA LISTE QUI A PU CHANGER
    DO_SELECT( LE );										--| LE SELECTIONNER
    DO_DRAW  ( LE );										--| ET LE DESSINER
    if (ACTIVE_TE_HDL /= null) and (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then				--| IL Y A UN NOM EN EDITION
      FIN_EDITION_NOM;										--| TERMINER L'EDITION DE CE NOM LA
    end if;
    ACTIVER_EDITION_NOM_ELEMENT( LE );									--| COMMENCER L'EDITION DE CE NOM CI
  end;
  SET_PORT( SAVE_PORT );
end;


--______________________________________________________________________________________________________________________

	procedure			EXEC_FERMETURE			( F :in out WINDOW; DIRECT :BOOLEAN;
								  INIT_LOC :POINT := (0,0) ) is	--| OPERE LA FERMETURE D'UNE FENETRE (A LA SOURIS OU AU RACCOURCI CLAVIER :DIRECT)
  ACTIVE_TE_HDL		: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;

  procedure SHOW_CLOSE_ORIGIN_OF_LIST( DL :FLIST ) is							--| QUAND ON FERME UNE FENETRE LISTE, ON RETABLIT L'ELEMENT ORIGINE A L'ETAT FERME
  begin
    if DL /= DESKTOP_LIST then									--| SI LA LISTE A LAQUELLE APPARTIENT L'ELEMENT N'EST PAS CELLE DU BUREAU (ELLE APPARTIENT A UNE FENETRE)
      declare
        ORIG_ELT		: FELT_IDX	:= DL.all.all.E.ORIG_ELT_IDX;					--| ALLER CHERCHER L'ELEMENT ORIGINE
        ORIG_LIST		: FLIST		:= DL.all.all.NEXT;
      begin
        if ORIG_LIST /= null  then									--| S'IL EXISTE UNE ORIGINE ( OUVERTE)
          declare
            ORIG_PORT	: GRAF_PORT	renames ORIG_LIST.all.all.E.DRAW_PORT;
          begin
            SET_PORT( ORIG_PORT );									--| PRENDRE LE PORT DE L'ELEMENT ORIGINE DE LA FENETRE ET S'Y METTRE
            if ORIG_PORT = GET_W_MGR_PORT then								--| SI CE PORT EST CELUI DU MANAGER
              CLIP_RECT ( ORIG_PORT.all.all.O.PORT_RECT );							--| RECONSTITUER SON CLIP FREQUEMMENT MODIFIE
              CLIP_ABOVE( NO_WINDOW );
            end if;
            SHOW_CLOSED ( (ORIG_LIST,ORIG_ELT) );								--| INDIQUER LA FERMETURE DE L'ELEMENT ORIGINE ASSOCIE A LA LISTE COURANTE
          end;
        end if;
      end;
    end if;
  end;
      
begin
  if not DIRECT then										--| SI L'ON NE FERME PAS PEREMPTOIREMENT (FERMETURE A LA SOURIS)
    declare
      FERMETURE		: BOOLEAN		:= TRACK_GO_AWAY( F, INIT_LOC );				--| ON SUIT LA SOURIS POUR SAVOIR S'IL FAUT FERMER
    begin 
      if not FERMETURE then return; end if;								--| SI L'ON NE FERME PAS, SORTIR
    end;
  end if;

  declare
    GENRE_FEN		: WIN_TYPE	:= TYPE_OF( F );						--| DE QUEL GENRE EST LA FENETRE FERMEE ?
  begin

    if GENRE_FEN = FOLDER_WIN then									--| POUR UNE FENETRE REPERTOIRE
      declare
        LDF		: FLIST		:= LIST_OF( F );						--| PRENDRE SA LISTE BUREAU
      begin
        if LDF /= TRASH_LIST then									--| MEMORISER SUR DISQUE LE RECTANGLE ET LE DEFILEMENT DE LA FENETRE
          declare											--| (INSIDE MACINTOSH : FRRECT ET FRSCROLL DU DINFO)
            use FILES;
            PORT		: GRAF_PORT		:= PORT_OF( F );
            R		: RECT		:= PORT.all.all.O.PORT_RECT;
            DEFIL		: constant POINT	:= R.TOP_LEFT;						--| ORIGINE LOCALE = POSITION DE DEFILEMENT
            ORIG_LST	: constant FLIST	:= LDF.all.all.NEXT;
            ORIG_IDX	: constant FELT_IDX	:= LDF.all.all.E.ORIG_ELT_IDX;
            NOM		: constant STRING	:= ORIG_LST.all.all.T( ORIG_IDX ).NAME.S(
						1 .. NATURAL( ORIG_LST.all.all.T( ORIG_IDX ).NAME.LEN ) );
            FI		: FINFO;
          begin
            OFFSET_RECT( R, - PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );					--| EN COORDONNEES GLOBALES (COMME REPORTE_PORTRECT)
            if EST_VOLUME( (ORIG_LST, ORIG_IDX) ) then							--| VOLUME DU BUREAU : ":" DANS SA RACINE
              GET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( ORIG_IDX ) ), FI );
              FI.WIN_PORT_RECT := R;
              FI.SCROLL_POS    := DEFIL;
              SET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( ORIG_IDX ) ), FI );
            else											--| DOSSIER : ":NOM" DANS LE DOSSIER QUI LE CONTIENT (LA RACINE
              GET_F_INFO( ':' & NOM, DOSSIER_DE( (ORIG_LST, ORIG_IDX) ), FI );					--| POUR UN DOSSIER POSE SUR LE BUREAU)
              FI.WIN_PORT_RECT := R;
              FI.SCROLL_POS    := DEFIL;
              SET_F_INFO( ':' & NOM, DOSSIER_DE( (ORIG_LST, ORIG_IDX) ), FI );
            end if;
            ORIG_LST.all.all.T( ORIG_IDX ).INFO.WIN_PORT_RECT := R;						--| ET DANS LA LISTE PARENTE
            ORIG_LST.all.all.T( ORIG_IDX ).INFO.SCROLL_POS    := DEFIL;
          exception
            when IO_EXCEPTIONS.NAME_ERROR =>								--| LOT 5H : L'ORIGINE A ETE DEPLACEE (UN DOSSIER OUVERT
              if LDF.all.all.E.FOLD /= NO_FOLDER then							--| RANGE DANS UN DOSSIER FERME) : LE DOSSIER EST CHERCHE
                begin										--| PAR LUI-MEME, DANS SON NOUVEAU PARENT. DETRUIT (JETE
                  declare										--| PUIS VIDE), RIEN A NOTER
                    CI_ICI	: constant CATINFO	:= GET_CAT_INFO( ":", LDF.all.all.E.FOLD );
                    PARENT	: constant FOLDER	:= ACCESS_FOLDER( "::", LDF.all.all.E.FOLD );
                    NOM_ICI	: constant STRING	:= CI_ICI.NAME.S( 1 .. NATURAL( CI_ICI.NAME.LEN ) );
                  begin
                    GET_F_INFO( ':' & NOM_ICI, PARENT, FI );
                    FI.WIN_PORT_RECT := R;
                    FI.SCROLL_POS    := DEFIL;
                    SET_F_INFO( ':' & NOM_ICI, PARENT, FI );
                  end;
                exception
                  when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => null;
                end;
              end if;
          end;
        end if;
        SHOW_CLOSE_ORIGIN_OF_LIST( LDF );								--| MONTRER L'ORIGINE DE LA LISTE COMME FERMEE
        ENABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ));						--| ON PEUT REOUVRIR L'ORIGINE
        DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( FERMER ) );						--| PLUS RIEN A FERMER
        MOVES.UPDATE_VOL_LIST( LDF );									--| METTRE A JOUR LES VOLUMES CONCERNES PAR LA LISTE
        if LDF /= TRASH_LIST then									--| SI LA LISTE N'EST PAS CELLE DE LA CORBEILLE
          DISPOSE( LDF );										--| ON LA DETRUIT (CONSERVER LA LISTE CORBEILLE POUR POUVOIR LA PRESENTER VOLUMES EJECTES)
        end if;
      end;

    elsif GENRE_FEN = INFO_WIN then
      declare
        EDIT_TAILLE_TAS	: TE_HDL		:= EDIT_OF( F );						--| CHAMP DE TAILLE MEMOIRE (APPLICATION) EVENTUEL
      begin
        LISTS.ENREGISTRE_MEMOIRE( F );								--| LA TAILLE TAPEE (LOT 4C)
        if EDIT_TAILLE_TAS /= null then
          if EDIT_TAILLE_TAS = ACTIVE_TE_HDL then								--| SI LE TEXTE COURANT EST CELUI DE LA TAILLE MEMOIRE
            TE_DEACTIVATE( ACTIVE_TE_HDL );								--| LE DESACTIVER
            ACTIVE_TE_HDL := null;									--| PLUS DE TEXTE EN EDITION
          end if;
          TE_DISPOSE( EDIT_TAILLE_TAS );								--| LE RELACHER
        end if;
      end;
      LISTS.INFO_FERMEE( F );										--| L'ELEMENT POURRA RECEVOIR UNE AUTRE FENETRE INFORMATION
               
    elsif GENRE_FEN = CLIP_WIN then									--| FENETRE PRESSE-PAPIER
      ENABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS ( MONTRE_PRESSE_PAPIER ) );					--| REAUTORISER L'OUVERTURE DU PRESSE PAPIER
      declare
        EDITCLIP		: TE_HDL		:= EDIT_OF( F );						--| EDITEUR EVENTUEL POUR LE PRESSE-PAPIER
      begin
        if EDITCLIP /= null then									--| S'IL Y A UN EDITEUR POUR LE CLIPBOARD
          TE_DISPOSE( EDITCLIP );									--| LE DETRUIRE
        end if;
        FEN_CLIP := NO_WINDOW;									--| LE PRESSE PAPIER N'EST PLUS SUR LE BUREAU
      end;
    end if;

    declare
      WINFO		: WIN_INFO	:= INFO( F ); 
    begin
      LISTS.DISPOSE( WINFO );										--| LIBERER L'INFORMATION DE FENETRE
    end;
  end;

  DISPOSE_WINDOW( F );										--| DESTRUCTION DE LA FENETRE FERMEE
      
  declare
    FRONT			: WINDOW		:= FRONT_WINDOW;						--| PRENDRE LA NOUVELLE FRONTALE
  begin
    if FRONT = NO_WINDOW then										--| PLUS DE FENETRE SUR LE BUREAU
      DISABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( RANGE_WINDOW ) );					--| PLUS RIEN A RANGER DANS CE CAS
      DISABLE_ITEM( M_FICHIER,   ELT_MENU_FICHIER'POS  ( FERMER ));						--| PLUS RIEN A FERMER NON PLUS
      DISABLE_ITEM( M_FICHIER,   ELT_MENU_FICHIER'POS  ( NOUVEAU_DOSSIER ) );					--| PAS DE CREATION DE REPERTOIRE SUR LE BUREAU (UNIQUEMENT LES VOLUMES)
      ENABLE_ITEM ( M_EDITION,   ELT_MENU_EDITION'POS  ( TOUT_SELECTIONNER ));					--| SELECTALL POSSIBLE SUR LE BUREAU (IL Y A AU MOINS LA CORBEILLE)
      CUR_LIST := DESKTOP_LIST;									--| S'IL N'Y A PLUS DE FENETRE, LA LISTE COURANTE EST LA LISTE BUREAU
    else												--| IN Y A ENCORE UNE FENETRE
      ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( FERMER ) );						--| IL RESTE UNE FENETRE A FERMER
      declare
        GENRE_FEN		: WIN_TYPE	:= TYPE_OF( FRONT );					--| PRENDRE SON TYPE
      begin
        if GENRE_FEN = FOLDER_WIN then									--| POUR UNE FENETRE REPERTOIRE
          declare
            LDF		: FLIST		:= LIST_OF( FRONT );					--| PRENDRE SA LISTE
          begin
            if LDF.all.all.T'LENGTH /= 0 then								--| S'IL Y A DES ELEMENTS
              ENABLE_ITEM( M_EDITION, ELT_MENU_EDITION'POS( TOUT_SELECTIONNER ) );				--| SELECT_ALL POSSIBLE
            end if;
            ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( NOUVEAU_DOSSIER ) );					--| AUTORISER LA CREATION DE DOSSIER
            CUR_LIST := LDF;										--| LA LISTE COURANTE DEVIENT CELLE DE LA FENETRE REPERTOIRE FRONTALE
          end;
        else											--| LA FRONTALE EST UNE FENETRE INFO OU PRESSE-PAPIER
          DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( NOUVEAU_DOSSIER ) );					--| POUR LES AUTRES FENETRES INTERDIRE LA CREATION DE DOSSIER
          CUR_LIST := DESKTOP_LIST;									--| S'IL N'Y A PLUS DE FENETRE DOSSIER, LA LISTE COURANTE EST LA LISTE BUREAU
        end if;
      end;
    end if;
  end;
end EXEC_FERMETURE;


--______________________________________________________________________________________________________________________

	function			EJECTION_PERMISE		( VOL :VOLUME )				--| LOT 5F : ON N'EJECTE, NE JETTE NI N'INITIALISE LE
return BOOLEAN is											--| VOLUME D'UNE APPLICATION QUI TOURNE : SA PARTIE
  NOM_VOL		: FILNAM;										--| RESSOURCES Y EST OUVERTE, ET FILES.EJECT NE VERIFIE
begin												--| PAS LES FICHIERS OUVERTS. UNE ALERTE LA NOMME
  for I in GLOBALES.PROGRAMMES'RANGE loop
    if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK
       and then GLOBALES.GLOBS( GADR( GLOBALES.PROGRAMMES( I ).T ) ).all.VOL_PROGRAMME = VOL then
      NAME_OF_VOL( VOL, NOM_VOL );
      DIALOGS.PARAM_TEXT( "Le volume """ & NOM_VOL.S( 1 .. NATURAL( NOM_VOL.LEN ) ) & """ est utilis" & E_AIGU
                          & " par l'application " & GLOBALES.PROGRAMMES( I ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( I ).NOM.LEN ) )
                          & ", qui tourne. Quittez-la d'abord." );
      declare
        INUTILE	: DIALOGS.ITEM_ID		:= DIALOGS.STOP_ALERT( -1 );
      begin
        null;
      end;
      return FALSE;
    end if;
  end loop;
  return TRUE;
end EJECTION_PERMISE;


--______________________________________________________________________________________________________________________

	procedure			REPORTE_PORTRECT			( F :WINDOW ) is			--| POUR LA RETAILLE ET LE TIRAGE DE FENETRE

begin
  if TYPE_OF( F ) = FOLDER_WIN then									--| POUR UNE FENETRE REPERTOIRE
    declare
      PORT		: GRAF_PORT	:= PORT_OF ( F );						--| PORT DE LA FENETRE
      PORT_RECT		: RECT		:= PORT.all.all.O.PORT_RECT;					--| PRENDRE LE RECTANGLE PORT FENETRE DONNE EN COORDONNEES LOCALES
      LIF			: FLIST		:= LIST_OF ( F );						--| LISTE BUREAU DE LA FENETRE
      ELT			: FELT_IDX	:= LIF.all.all.E.ORIG_ELT_IDX;				--| INDICE D'ELEMENT ORIGINE
      ORIG_LST		: FLIST		:= LIF.all.all.NEXT;					--| LA LISTE PARENTE EST DANS LE CHAMP NEXT DE LA HDL TABLE
    begin 
      if ORIG_LST /= null then									--| S'IL Y A UNE LISTE ORIGINE POUR LA FENETRE
        OFFSET_RECT( PORT_RECT, - PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );					--| METTRE EN GLOBAL LE RECTANGLE DU PORT 
        declare
          FI		: FINFO		renames ORIG_LST.all.all.T(ELT).INFO;				--| ACCEDER AU FINFO DE L'ELEMENT ORIGINE
        begin
          ORIG_LST.all.all.E.MODIFIED := TRUE;								--| INDIQUER QUE LA LISTE A ETE MODIFIEE
          FI.WIN_PORT_RECT := PORT_RECT;								--| METTRE A JOUR SON RECTANGLE DE FENETRE
          FI.FLAGS( MODIFIED ) := TRUE;									--| INDIQUER QUE L'ELEMENT A ETE MODIFIE
        end;
      end if;
    end;
  end if;

end	REPORTE_PORTRECT;

--______________________________________________________________________________________________________________________

	procedure			ETAT_SELECTION_ORIGIN_OF_LIST		( DL :FLIST; SELSTATE :BOOLEAN ) is

begin
  if ( DL /= null ) and ( DL /= DESKTOP_LIST ) then							--| S'IL Y A UNE LISTE COURANTE ET QUE CE N'EST PAS CELLE DU BUREAU (IL FAUT UNE ORIGINE)
    declare
      ORIGELT		: FELT_REF	:= (DL.all.all.NEXT, DL.all.all.E.ORIG_ELT_IDX);			--| DETERMINER L'ELEMENT ORIGINE
    begin
      if ORIGELT /= (null,1) then									--| S'IL EXISTE UNE LISTE ORIGINE (OUVERTE)
        declare
          SAVE_PORT		: GRAF_PORT	:= GET_PORT;						--| SAUVER LE PORT ACTUEL
          ORIGLIST		: FLIST		:= DL.all.all.NEXT;						--| PRENDRE LA LISTE ORIGINE DANS LE CHAMP NEXT
        begin
          SET_PORT( ORIGLIST.all.all.E.DRAW_PORT );							--| SE METTRE SUR LE PORT GRAPHIQUE DE L'ICONE
          if ORIGLIST = DESKTOP_LIST then								--| SI L'ORIGINE EST SUR LE BUREAU
            CLIP_RECT   ( GET_W_MGR_PORT.all.all.O.PORT_RECT );						--| METTRE LA DECOUPE SUR LE RECTANGLE DE PORT
            CLIP_ABOVE  ( NO_WINDOW );									--| RECONSTITUER LE CLIP FREQUEMMENT MODIFIE DU BUREAU
            DESELECT_ALL( ORIGLIST );									--| IL PEUT Y AVOIR UN ELEMENT BUREAU AUTRE SELECTIONNE SANS COMMUTATION DE LISTE COURANTE (INSERTION DE DISQUE)
            if SELSTATE then										--| ON DEMANDE A SELECTIONNER
              DO_SELECT ( ORIGELT );									--| SELECTIONNER L'ELEMENT ORIGINE
            end if;
          else											--| AUTRE LISTE QUE LE BUREAU
            if SELSTATE then										--| SELECTIONNER OU NON L'ELEMENT ORIGINE ASSOCIE A LA LISTE COURANTE
              DO_SELECT( ORIGELT ); 
            else
              DESELECT( ORIGELT );
            end if;
          end if;
          SET_PORT( SAVE_PORT );									--| RESTAURER LE PORT GRAPHIQUE COURANT
        end;
      end if;
    end;
  end if;

end	ETAT_SELECTION_ORIGIN_OF_LIST;


--______________________________________________________________________________________________________________________

	procedure			SELECT_ORIGINE			( F :WINDOW ) is

  ACTIVE_TE_HDL		: TE_HDL		renames FINDER_GLOBS.ACTIVE_TE_HDL;
begin
  if (ACTIVE_TE_HDL /= null) and (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then				--| IL Y A UN NOM EN EDITION
    FIN_EDITION_NOM;										--| TERMINER L'EDITION DE CE NOM LA PARCE QUE L'ON A CLIQUE DANS DRAG OU GROW
  end if;
  ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( FERMER ) );							--| ON ARRIVE ICI PARCE QU'UNE  EST CHOISIE, IL EST POSSIBLE DE FERMER QUELQUECHOSE
  declare
    FRONT			: WINDOW		:= FRONT_WINDOW;
  begin
    if F /= FRONT then										--| SI LA FENETRE TRAITEE N'EST PAS LA FRONTALE
      if TYPE_OF( FRONT ) = FOLDER_WIN then								--| POUR UNE FENETRE REPERTOIRE
        ETAT_SELECTION_ORIGIN_OF_LIST( LIST_OF( FRONT ), FALSE );						--| DESELECTIONNER L'ORIGINE DE LA LISTE
      end if;
    end if;
  end;
      
  if TYPE_OF( F ) = FOLDER_WIN then									--| POUR UNE FENETRE REPERTOIRE
    CUR_LIST := LIST_OF( F );										--| PRENDRE SA LISTE COMME COURANTE
    if (CUR_LIST /= TRASH_LIST) then									--| FENETRE REPERTOIRE NON CORBEILLE
      ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( NOUVEAU_DOSSIER ) );					--| CREATION DE DOSSIER POSSIBLE	
    end if;
    ETAT_SELECTION_ORIGIN_OF_LIST( CUR_LIST, TRUE );							--| SELECTIONNER L'ORIGINE DE LA LISTE CHOISIE
  else												--| FENETRE CLIP OU INFORMATION
    CUR_LIST := null;										--| PAS DE LISTE COURANTE
    DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( NOUVEAU_DOSSIER ) );					--| PAS DE CREATION DE DOSSIER
  end if;
end SELECT_ORIGINE;





--======================================================================================================================

		package			SCROLLERS				is

--======================================================================================================================
      
  function TEST_ET_ACTION_BARRES ( PT :POINT; F :WINDOW ) return BOOLEAN;
      
--======================================================================================================================
end SCROLLERS;			use SCROLLERS;
package body SCROLLERS is separate;			pragma PAGE;





--______________________________________________________________________________________________________________________

	procedure			TRAITE_CLIC_CONTENU			( OU :WIN_ZONE; F :WINDOW;
								  EVT :EVENTS. EVENT_RECORD ) is

  use MENUS, TEXT_EDIT;
  LISTE_CONCERNEE		: FLIST;
  PT_INITIAL		: POINT;
         
--______________________________________________________________________________________________________________________

	procedure			CLIC_IN_ICON_OF_ELEMENT		( WI :WINDOW; WF :in out WINDOW;
								  LE :FELT_REF; CLIC_PT : POINT;
								  PT_FINAL :in out POINT ) is

    use MENUS;
    DINFO			: FINFO			renames LE.LST.all.all.T( LE.IDX ).INFO;
  begin
    if not DINFO.FLAGS( SELECTED ) then									--| SI LE DIT ELEMENT N'EST PAS DEJA SELECTIONNE
      if not EVT.MODIF( MAJUSCULE ) then								--| ET S'IL N'Y A PAS D'EXTENSION DE SELECTION
        declare
          CL		: FLIST			:= CUR_LIST; 
        begin
          DESELECT_ALL( CL );										--| DESELECTIONNER TOUT LE MONDE
        end;
      end if;
      DO_SELECT( LE );										--| SELECTIONNER L'ELEMENT
      ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );						--| UN ELEMENT SELECTIONNE EST SUSCEPTIBLE D'ETRE OUVERT
      ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( IMPRIMER ) );						--| OU D'ETRE IMPRIME, S'IL EST UN DOCUMENT (LOT 4C)
            
      if CUR_LIST = DESKTOP_LIST then									--| ON EST SUR LE BUREAU DANS UNE ICONE
        if not EVT.MODIF( MAJUSCULE ) then
          DISABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( EJECTER ) );					--| ET S'IL N'Y A PAS D'EXTENSION DE SELECTION, PLUS D'EJECTION (PLUS DE VOLUME SELECTIONNE)
          if DINFO.ICON_ID = TOOL_UTILS.DISK_ICON_ID then							--| SI L'ON A CHOISI UN VOLUME DISQUETTE
            ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( EJECTER ) );					--| ON PEUT L'EJECTER
          end if;
          if EST_VOLUME( LE ) and then VOLUMES_DU_BUREAU( LE.IDX ) /= NO_VOLUME					--| UN VOLUME DU BUREAU, AUTRE QUE CELUI DE DEMARRAGE (PARVOL DU
             and then VOLUMES_DU_BUREAU( LE.IDX ) /= BOOT_VOL then						--| BUREAU RENDAIT TOUJOURS NO_VOLUME)
            ENABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( INITIALISER ) );				--| ON PEUT LE FORMATTER
          else DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( INITIALISER ) );				--| SINON ON NE PEUT PAS LE FORMATTER
          end if;
        else DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( EJECTER ) );					--| ON A CLIQUE SUR LA CORBEILLE
        end if;
      end if;
    end if;
         
    declare
      WPR			: RECT		:= GET_W_MGR_PORT.all.all.O.PORT_RECT;
      LISTRGN		: RGN_HDL		:= NEW_RGN;
      OFS			: POINT;
      DRAGOK		: BOOLEAN;
      PT_INITIAL		: POINT		:= CLIC_PT;
    begin
      LISTS.DRAG( CUR_LIST, PT_INITIAL, WPR, WPR, NO_CONSTRAINT, LISTRGN, OFS, DRAGOK );				--| SUIVRE LE GLISSEMENT ET RENDRE LE DECALAGE DANS LE PORT AWMANAGER
      DISPOSE_RGN( LISTRGN );										--| LA REGION DE TIRAGE NE SERT PLUS (ELLE RESTAIT ALLOUEE EN CAS D'ABANDON)
      if DRAGOK then										--| IL Y A EU UN GLISSEMENT SUPERIEUR A 4 PIXELS
        PT_INITIAL := LOCAL_TO_GLOBAL( PT_INITIAL );							--| REMETTRE LE POINT DE DEPART EN COORDONNEES GLOBALES
        PT_FINAL   := PT_INITIAL + OFS;									--| DETERMINER LE POINT FINAL EN COORDONNEES GLOBALES
        declare
          OUFINAL		: WIN_ZONE;
        begin
          FIND_WINDOW( PT_FINAL, WF, OUFINAL );								--| CHERCHER L'EMPLACEMENT DU POINT FINAL DONNE EN COORDONNEES GLOBALES ET DONNER LE PORT CONCERNE
          if (OUFINAL = IN_DESK) or (OUFINAL = IN_CONTENT) then						--| POSE SUR LE BUREAU OU DANS LE CONTENU D'UNE FENETRE
            declare
              P		: GRAF_PORT	:= GET_W_MGR_PORT;						--| LE BUREAU (WF = NO_WINDOW : PORT_OF LEVAIT CONSTRAINT_ERROR)
            begin											--| EST TRACE DANS LE PORT DU GESTIONNAIRE DE FENETRES
              if OUFINAL = IN_CONTENT then P := PORT_OF( WF ); end if;
              PT_INITIAL := GLOBAL_TO_LOCAL( PT_INITIAL );							--| REPLACER LE POINT INITIAL EN COORDONNEES LOCALES DANS SON PORT INITIAL
              SET_PORT( P );
              PT_FINAL := GLOBAL_TO_LOCAL( PT_FINAL );
              MOVES.DEPLACE_ELEMENTS( WI, WF, PT_INITIAL, PT_FINAL );						--| DEPLACER LES ELEMENTS SELECTIONNES (DEPLACE_ELEMENTS INVALIDE
            end;											--| LES PLACES QUITTEES ET OCCUPEES)
          end if;
        end;
      else											--| PAS DE GLISSEMENT SIGNIFICATIF
        declare
          ECART		: POINT		:= EVT.WHERE - MUPLOC;					--| ECARTS ENTRE LE CLIQUE ET LA REMONTEE
          DOUBLEDUR		: DURATION	:= EVENTS.GET_DBL_TIME;
          DT		: DURATION	:= CALENDAR."-"( EVT.TIME , MUPTIME );
          use CALENDAR;
        begin
          if ECART.H < 0 then ECART.H := -ECART.H; end if;							--| METTRE EN VALEUR ABSOLUE
          if ECART.V < 0 then ECART.V := -ECART.V; end if;							--| METTRE EN VALEUR ABSOLUE
          if (ECART.H < 4) and (ECART.V < 4) and (DT < DOUBLEDUR) then					--| SI ECARTS ASSEZ PETITS EN ESPACE ET EN TEMPS, ON A UN DOUBLE CLIC
            declare
              CL		: FLIST		:= CUR_LIST; 
            begin
             OPEN_ELEMENTS ( CL );									--| FAIRE L'OUVERTURE DES ELEMENTS SELECTIONNES
            end;
          end if;
        end;
        WF := FRONT_WINDOW;										--| PRENDRE LA FENETRE FRONTALE
        if WF /= NO_WINDOW and then HILITED( WF ) then							--| IN Y EN A UNE ET ELLE EST ACTIVEE
          ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( FERMER ) );						--| SI A LA SUITE DES OUVERTURES IL Y A UNE FENETRE FERMABLE, AUTORISER LE MENU QUI POUVAIT ETRE INTERDIT
          if TYPE_OF( WF ) = FOLDER_WIN then								--| SI LA FENETRE FRONTALE EST UNE FENETRE REPERTOIRE
            ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( NOUVEAU_DOSSIER ) );					--| AUTORISER LA CREATION DE REPERTOIRE
          end if;
        end if;
      end if;
    end;
  end	CLIC_IN_ICON_OF_ELEMENT;


--______________________________________________________________________________________________________________________

	procedure			TRAITE_ELEMENT_TOUCHE			is

    ACTIVE_TE_HDL		: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
    EL			: FELT_REF;
    DANS_NOM		: BOOLEAN;
  begin
    FIND_ELEMENT( PT_INITIAL, CUR_LIST, DANS_NOM, EL );							--| RECHERCHER UN EVENTUEL ELEMENT POINTE

    if ACTIVE_TE_HDL /= null then									--| IL Y A UN NOM EN EDITION (ON EST RESTE DANS LA MEME LISTE QUE LA COURANTE)
      if (EL /= EDIT_CMDS.ELT_EN_EDITION) or not(DANS_NOM) then						--| SI CE N'EST PAS CELUI POINTE OU QUE C'EST LE MEME MAIS QUE L'ON EST HORS DU NOM
        FIN_EDITION_NOM;										--| TERMINER L'EDITION
      end if;
    end if;
         
--| LE CHOIX D'UN ELEMENT DANS UNE FENETRE PROVOQUE LA DESELECTION DE L'ELEMENT ASSOCIE A LA FENETRE
    if EL /= (null,1) then										--| UN ELEMENT EST CHOISI
      ETAT_SELECTION_ORIGIN_OF_LIST( CUR_LIST, FALSE );							--| LE PARENT DE LA LISTE DANS LAQUELLE IL EST PRIS EST ETEINT
      ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS ( OUVRIR ) );						--| IL EST POSSIBLE D'OUVRIR L'ELEMENT
      if DANS_NOM then										--| ON A CLIQUE SUR LE NOM DE L'ICONE
        if ACTIVE_TE_HDL = null then									--| S'IL N'Y A PAS D'EDITION EN COURS
          ACTIVER_EDITION_NOM_ELEMENT( EL );								--| ACTIVER L'EDITION DE NOM
        else											--| S'IL Y A DEJA UNE EDITION EN COURS
          TE_CLICK( PT_INITIAL, FALSE, ACTIVE_TE_HDL );							--| TRAITER LE CLIQUE EN TEXTE
          POSITIONNE_LE_MENU_EDITION;									--| ET POSITIONNER LES ITEMS DU MENU D'EDITION
        end if;
      else
        declare
          WF	: WINDOW;
          PT_FINAL	: POINT;
        begin
          CLIC_IN_ICON_OF_ELEMENT( F, WF, EL, PT_INITIAL, PT_FINAL );						--| TRAITER LE CLIC DANS L'ICONE POUR LE TIRAGE OU L'OUVERTURE
        end;
      end if;
            
--| LE CLIC DANS UNE FENETRE REPERTOIRE HORS DE TOUT ELEMENT PROVOQUE UNE DESELECTION DANS LA LISTE COURANTE DE CE REPERTOIRE ET LA SELECTION DE L'ELEMENT ASSOCIE A LA FENETRE (SAUF S'IL Y A EXTENSION DE SELECTION)
    else												--| AUCUN ELEMENT N'EST CHOISI
      if not EVT.MODIF( MAJUSCULE ) then								--| PAS D'EXTENSION DE SELECTION
        declare
          LC		: FLIST	:= CUR_LIST; 
        begin
          DESELECT_ALL( LC );										--| TOUT DESELECTIONNER
        end;
        DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );						--| AUCUN ELEMENT SELECTIONNE N'EST SUSCEPTIBLE D'ETRE OUVERT
        DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( IMPRIMER ) );
      end if;
      if OU /= IN_DESK then										--| UN CLIC DANS UNE  MAIS SUR AUCUN ELEMENT
        ETAT_SELECTION_ORIGIN_OF_LIST( CUR_LIST, TRUE );							--| SELECTIONNER LE PARENT DE SA LISTE S'IL EST PRESENT DANS UNE LISTE
        ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS ( FERMER ) );						--| IL EST POSSIBLE DE FERMER LA FENETRE CHOISIE
      end if;
    end if;

  end	TRAITE_ELEMENT_TOUCHE;


--______________________________________________________________________________________________________________________

	procedure			TRAITE_FENETRE_DOSSIER			is

    ACTIVE_TE_HDL		: TE_HDL		renames FINDER_GLOBS.ACTIVE_TE_HDL;
  begin
    LISTE_CONCERNEE := LIST_OF( F );									--| LA LISTE CONCERNEE EST CELLE DE LA FENETRE
         
    if LISTE_CONCERNEE = TRASH_LIST then
      DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( NOUVEAU_DOSSIER ) );					--| SI L'ON A CLIQUE DANS LA CORBEILLE PAS DE CREATION DE DOSSIER
    else												--| SINON, AUTRE FENETRE REPERTOIRE
      ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( NOUVEAU_DOSSIER ) );					--| CREATION DE DOSSIER POSSIBLE
      ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( EJECTER ) );						--| AUTORISER L'EJECTION D'UN VOLUME ASSOCIE A LA FENETRE EN AVANT PLAN
    end if;
    DISABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( INITIALISER ) );					--| INITIALIZE PORTE SUR LES DISQUES SELECTIONNES DU BUREAU
            
    if LISTE_CONCERNEE /= CUR_LIST then									--| SI LE POINTE INTERESSE UNE AUTRE LISTE QUE CELLE COURAMMENT UTILISEE
      if ACTIVE_TE_HDL /= null then									--| S'IL Y AVAIT UN NOM EN EDITIONS (DANS CETTE LISTE)
        EDIT_CMDS.FIN_EDITION_NOM;									--| Y METTRE FIN
      end if;
              
      declare
        LC		: FLIST		:= CUR_LIST; 
      begin
        DESELECT_ALL( LC );										--| TOUT DESELECTIONNER DANS CETTE LISTE
      end;
               
      ETAT_SELECTION_ORIGIN_OF_LIST( CUR_LIST, FALSE );							--| ET DESELECTIONNER SON PARENT S'IL EST PRESENT DANS UNE LISTE
      CUR_LIST := LISTE_CONCERNEE; 									--| PUIS MENTIONNER LA LISTE POINTEE COMME LISTE COURANTE
    end if;
         
    TRAITE_ELEMENT_TOUCHE;
         
  end	TRAITE_FENETRE_DOSSIER;


begin
  PT_INITIAL :=  EVT.WHERE;										--| POINT INITIAL LE LIEU DU CLIC
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	CLIC DANS LE FOND DE BUREAU
  if OU = IN_DESK then										--| SI ON A CLIQUE DANS LE BUREAU
    SET_PORT( GET_W_MGR_PORT );									--| PASSER AU PORT FENETRES
    LISTE_CONCERNEE := DESKTOP_LIST;									--| LA LISTE BUREAU EST CONCERNEE
    if CUR_LIST /= DESKTOP_LIST then									--| ON VIENT D'UNE LISTE DIFFERENTE DU BUREAU VERS LE BUREAU
      DESELECT_ALL( CUR_LIST );									--| TOUT DESELECTIONNER DANS LA LISTE COURANTE NON BUREAU
      CUR_LIST := DESKTOP_LIST;									--| PASSER A LA LISTE BUREAU
      DISABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( EJECTER ) );						--| LE POINTE TOMBE HORS D'UN VOLUME, PLUS D'EJECTION
    end if;

    CLIP_RECT ( GET_W_MGR_PORT.all.all.O.PORT_RECT );							--| RECONSTITUER SON CLIP FREQUEMMENT MODIFIE
    CLIP_ABOVE( NO_WINDOW );
    PT_INITIAL := GLOBAL_TO_LOCAL( PT_INITIAL );
    TRAITE_ELEMENT_TOUCHE;
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	CLIC DANS UNE FENETRE
  else												--| ON A CLIQUE DANS LE CONTENU D'UNE FENETRE
    declare
      GENRE_FEN		: WIN_TYPE	:= TYPE_OF ( F );						--| GENRE DE LA FENETRE CLIQUEE
    begin
      SELECT_WINDOW ( F );										--| METTRE LA FENETRE EN AVANT

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	CLIC DANS UNE FENETRE DOSSIER
      if GENRE_FEN = FOLDER_WIN then									--| POUR UNE FENETRE REPERTOIRE
        PT_INITIAL := GLOBAL_TO_LOCAL( PT_INITIAL );							--| METTRE LE POINT DE CLIQUE INITIAL EN COORDONNEES LOCALES DU PORT FENETRE
        if TEST_ET_ACTION_BARRES( PT_INITIAL, F ) then							--| REGARDER SI LE CLIQUE INTERESSE LES BARRES DE DEFILEMENT
          return;											--| TERMINE SI ON A CLIQUE UNE BARRE DE DEFILEMENT
        end if;
        TRAITE_FENETRE_DOSSIER;									--| TRAITEMENT POUR UNE FENETRE DOSSIER

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	CLIC DANS UNE FENETRE PRESSE-PAPIER OU D'INFORMATION
      elsif (GENRE_FEN = CLIP_WIN) or (GENRE_FEN = INFO_WIN) then
        ETAT_SELECTION_ORIGIN_OF_LIST( CUR_LIST, FALSE );
        CUR_LIST := null;
        DISABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS( NOUVEAU_DOSSIER ) );					--| PAS DE LISTE NI DE CREATION DE NOUVEAU DOSSIER 
        if GENRE_FEN = INFO_WIN then
          if EDIT_OF( F ) /= null then									--| UNE APPLICATION : CHAMP DE TAILLE MEMOIRE
            declare
              EDITEUR		: TE_HDL		:= EDIT_OF( F );
              PT_INITIAL		: POINT		:= EVT.WHERE;					--| TRANSFORMER LE POINT
              SAVE_PORT		: GRAF_PORT	:= GET_PORT;
              ACTIVE_TE_HDL		: TE_HDL		renames FINDER_GLOBS.ACTIVE_TE_HDL;
            begin
              SET_PORT( PORT_OF( F ) );
              PT_INITIAL := GLOBAL_TO_LOCAL( PT_INITIAL );
              SET_PORT( SAVE_PORT );
              if PT_IN_RECT( PT_INITIAL, EDITEUR.all.all.E.DEST_RECT ) then
                if ACTIVE_TE_HDL /= null and then GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE then	--| UN NOM EN EDITION SE TERMINE (LOT 4C)
                  EDIT_CMDS.FIN_EDITION_NOM;
                end if;
                TE_ACTIVATE( EDITEUR );
                GENRE_D_ACTIVE_TE_HDL := EDITEUR_INFO;						--| LES TOUCHES IRONT AU CHAMP (LOT 4C)
                ACTIVE_TE_HDL := EDITEUR;								--| ACTIVER LE TEXTE COMMENTAIRE DE LA FENETRE D'INFORMATION
                TE_CLICK( PT_INITIAL, FALSE, EDITEUR );							--| GERER LE CLIQUE
                EDIT_CMDS.POSITIONNE_LE_MENU_EDITION;
              end if;
            end;
          end if;
          return;											--| TERMINE POUR UNE LISTE NON REPERTOIRE
        end if;
      end if;
    end;    
  end if;

end	TRAITE_CLIC_CONTENU;


--______________________________________________________________________________________________________________________

	procedure				ACTIVER				( F :WINDOW ) is

  INFO_FEN		: WIN_INFO		:= INFO( F );
  GENRE_FEN		: WIN_TYPE		:= TYPE_OF( F );
begin
  if GENRE_FEN = FOLDER_WIN then									--| POUR UNE FENETRE REPERTOIRE
    declare
      SAVE_PORT		: GRAF_PORT		:= GET_PORT;					--| GARER LE PORT COURANT
    begin
      SET_PORT( PORT_OF( F ) );									--| ET PASSER AU PORT FENETRE POUR L'INVALIDATION DES BARRES
      declare
        HBARREHORIZ		: CONTROL		:= CONTROL_LIST_OF( F );					--| POINTER LE CONTROLE DE BARRE HORIZONTALE
        HBARREVERTIC	: CONTROL		:= NEXT_OF( HBARREHORIZ );					--| POINTER LE CONTROLE DE BARRE VERTICALE
      begin
        INVAL_RECT( BOX_OF( HBARREHORIZ ) );
        INVAL_RECT( BOX_OF( HBARREVERTIC ) );
      end;
      declare
        CF		: RECT		:= PORT_OF( F ).all.all.O.PORT_RECT;				--| RECTANGLE PORT DE FENETRE POUR AVOIR SON COIN INFERIEUR DROIT
        RECT_RETAILLE	: RECT		:= ( CF.BOT_RIGHT - (SCROLLER_WIDTH +1, SCROLLER_WIDTH +1),
					     CF.BOT_RIGHT );					--| RECTANGLE DE RETAILLE DE LA FENETTRE
      begin
        INVAL_RECT( RECT_RETAILLE );									--| INVALIDER CE CARRE DE RETAILLE POUR LA MISE A JOUR
      end;
      SET_PORT( SAVE_PORT );										--| RESTAURER LE PORT ANTERIEUR
    end;
         
  elsif GENRE_FEN = INFO_WIN then
    null;
  elsif GENRE_FEN = CLIP_WIN then
    null;
  end if;

end	ACTIVER;
	--------------------------------------------------------------------------------------------------------------

--______________________________________________________________________________________________________________________

	procedure			DESACTIVER			( F :WINDOW ) is

  ACTIVE_TE_HDL		: TE_HDL		renames FINDER_GLOBS.ACTIVE_TE_HDL;
  INFO_FEN		: WIN_INFO	:= INFO( F );
  GENRE_FEN		: WIN_TYPE	:= TYPE_OF( F );
begin
  if GENRE_FEN = FOLDER_WIN then									--| POUR UNE FENETRE REPERTOIRE
    declare
      SAVE_PORT		: GRAF_PORT	:= GET_PORT;						--| CONSERVER LE PORT COURANT
      PORT		: GRAF_PORT	:= PORT_OF ( F );						--| ACCES AU PORT FENETRE
      PORT_RECT		: RECT		:= PORT.all.all.O.PORT_RECT;
    begin
      SET_PORT ( PORT );										--| ET PASSER AU PORT FENETRE POUR L'INVALIDATION DES BARRES
      CLIP_RECT( PORT_RECT );										--| REMETTRE LE CLIP POUR CACHER LES BARRES
      declare
        HBARREHORIZ		: CONTROL		:= CONTROL_LIST_OF( F );					--| POINTER LE CONTROL DE BARRE HORIZONTALE
        HBARREVERTIC	: CONTROL		:= NEXT_OF( HBARREHORIZ );					--| POINTER LE CONTROL DE BARRE VERTICALE
      begin
        HIDE_CONTROL( HBARREHORIZ );									--| CACHER L'ANCIENNE BARRE DE DEFILEMENT HORIZONTAL (CE QUI ACCUMULE LE RECTANGLE POUR MISE A JOUR)
        HIDE_CONTROL( HBARREVERTIC );									--| CACHER LA BARRE VERTICALE (ACCUMULE SON RECTANGLE EN MISE A JOUR)
      end;
      declare
        RECT_RETAILLE: RECT	:= ( PORT_RECT.BOT_RIGHT - (SCROLLER_WIDTH +1,SCROLLER_WIDTH +1),
			     PORT_RECT.BOT_RIGHT );
      begin
        INVAL_RECT( RECT_RETAILLE );									--| INVALIDER CE CARRE POUR LA MISE A JOUR
      end;
      SET_PORT( SAVE_PORT );
    end;
  elsif GENRE_FEN = INFO_WIN then
    if EDIT_OF( F ) /= null then									--| UNE APPLICATION : CHAMP DE TAILLE MEMOIRE
      TE_DEACTIVATE( EDIT_OF( F ) ); 									--| DESACTIVER LE DERNIER CHAMP DE TAILLE MEMOIRE OUVERT
      ACTIVE_TE_HDL := null;
    end if;
         
  elsif GENRE_FEN = CLIP_WIN then
    null;
  end if;

end	DESACTIVER;
	--------------------------------------------------------------------------------------------------------------

function TO_WINDOW is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );					--| POUR PASSER LE EVT.CONTENU.MESSAGE EN 


--______________________________________________________________________________________________________________________

	procedure			MAJ_WINDOW			( EVT :EVENTS.EVENT_RECORD ) is

  F		: WINDOW		:= TO_WINDOW( EVT.MESSAGE );						--| LA FENETRE CONCERNEE EST DANS LE MESSAGE
begin
  if F = NO_WINDOW then										--| NULL WINDOW CAS SPECIAL DU BUREAU
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|		BUREAU
UPDATE_DESK:
    declare
      PDF			: GRAF_PORT	:= GET_W_MGR_PORT;						--| PRENDRE LE PORT DE GESTION DES FENETRES
      SAVE_PORT		: GRAF_PORT	:= GET_PORT;						--| GARER LE PORT COURANT
      CADREPDF		: RECT		:= PDF.all.all.O.PORT_RECT;					--| CADRE DU PORT DES FENETRES
    begin
      SET_PORT  ( PDF );										--| PASSER AU PORT DU GESTIONNAIRE DES FENETRES
      CLIP_RECT ( CADREPDF );										--| REMETTRE LE CLIP DU PORT DES FENETRES A LA PARTIE VISIBLE DU RECT DE PORT
      CLIP_ABOVE( NO_WINDOW );									--| METTRE LA DECOUPE DU PORT DES FENETRES AUTOUR DES FENETRES COUVRANT LE BUREAU
      WINDOWS.BEGIN_UPDATE( F );									--| SE METTRE EN MISE A JOUR
      ERASE_RECT ( CADREPDF );									--| NETTOYER LE PORTRECT CLIPPE AVANT DESSIN
      LISTS.DO_DRAW( DESKTOP_LIST );									--| REDESSINER LA LISTE BUREAU
      WINDOWS.END_UPDATE( F );									--| FIN DE MISE A JOUR
      SET_PORT( SAVE_PORT );										--| REMETTRE LE PORT ANTERIEUR
    end UPDATE_DESK;
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					FENETRE
  else
UPDATE_WINDOW:											--| FENETRES AU DESSUS DU FOND DE BUREAU
    declare
      FPORT		: GRAF_PORT	:= PORT_OF ( F );
      CADRE_PORT_FEN	: RECT		:= FPORT.all.all.O.PORT_RECT;					--| CADRE DU PORT DE FENETRE EN COORDONNEES LOCALES DU PORT DE LA FENETRE
      RECT_CLIP		: RECT		:= CADRE_PORT_FEN;						--| RECTANGLE DE DECOUPE POUR TRACER DANS LA FENETRE REPERTOIRE
      GENRE_FEN		: WIN_TYPE	:= TYPE_OF ( F );						--| TYPE DE FENETRE POUR DIFFERENCIER LE TRAITEMENT
    begin
      if GENRE_FEN = FOLDER_WIN then									--| FENETRE DOSSIER
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					FENETRE DOSSIER
UPDATE_FOLDER_WINDOW:
        declare
          SAVE_PORT		: GRAF_PORT	:= GET_PORT;						--| GARER LE PORT COURANT
        begin
          SET_PORT    ( FPORT );									--| SE METTRE SUR CELUI DE LA FENETRE
          CLIP_RECT   ( RECT_CLIP );									--| METTRE LE CLIP AU MAX DU PORT FENETRE (TRACE EVENTUEL DES BARRES DE DEFILEMENT)
          BEGIN_UPDATE( F );										--| SE METTRE EN MISE A JOUR
          ERASE_RECT  ( CADRE_PORT_FEN );								--| NETTOYER LE PORTRECT AVANT DESSIN
          DRAW_GROW_ICON( F );									--| DESSINER L ICONE D AGRANDISSEMENT
          CONTROLS.DRAW_CONTROLS( F );									--| LOT 6O : ET LES BARRES DE DEFILEMENT (ELLES
												--| N'ETAIENT RETRACEES QUE PAR HILITE_CONTROL,
												--| DANS ACTIVATE_SCROLLERS)
          RECT_CLIP := ZONE_ICONES( RECT_CLIP );								--| REAJUSTER POUR EXCLURE LES BARRES DE DEFILEMENT
          CLIP_RECT( RECT_CLIP );									--| METTRE LE CLIP SUR LA SEULE REGION DES ICONES (ETAT PAR DEFAUT POUR TOUT TRACE HORS MISE A JOUR)
          DO_DRAW  ( LIST_OF( F ) );									--| DESSINER LA LISTE DANS LE CLIP REDUIT, DANS LE PORT DE LA FENETRE
          declare
            EDITEUR		: TE_HDL		:= EDIT_OF( F );						--| EDITEUR EVENTUEL (DE NOM)
          begin
            if EDITEUR /= null then									--| LA FENETRE A UN NOM EN EDITION
              TE_UPDATE( EDITEUR.all.all.E.VIEW_RECT, EDITEUR );						--| METTRE A JOUR L'EDITEUR
            end if;
          end;
          END_UPDATE( F );										--| FIN DE CUMUL MISE A JOUR FENETRE
          SET_PORT ( SAVE_PORT );									--| RESTAURER LE PORT ANTERIEUR APRES LE TRACE (ETAIT AVANT DO_DRAW)
          if F = FRONT_WINDOW then									--| POUR LA FRONTALE
            LISTS.ACTIVATE_SCROLLERS( F );								--| ACTIVER OU DESACTIVER AU BESOIN LES BARRES APRES LE _ENDUPDATE QUI REDUIT LE VISRGN
          end if;
        end UPDATE_FOLDER_WINDOW;
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					FENETRE INFO
      elsif GENRE_FEN = INFO_WIN then
        WINDOWS.BEGIN_UPDATE( F );									--| SE METTRE EN MISE A JOUR
        ERASE_RECT( CADRE_PORT_FEN );									--| NETTOYER LE PORTRECT AVANT DESSIN
        DRAW_INFO_CONTENT( F );									--| DESSINER LE CONTENU DE LA FENETRE
        if EDIT_OF( F ) /= null then									--| UNE APPLICATION : CHAMP DE TAILLE MEMOIRE
          declare HEAPSIZETEXT	: TE_HDL	:= EDIT_OF( F );						--| EDITEUR TEXTE POUR LA TAILLE MEMOIRE
          begin TE_UPDATE( HEAPSIZETEXT.all.all.E.DEST_RECT, HEAPSIZETEXT ); end;				--| METTRE A JOUR L'EDITEUR
        end if;
        WINDOWS.END_UPDATE( F );									--| FIN DE MISE A JOUR
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					FENETRE PRESSE-PAPIER
      elsif GENRE_FEN = CLIP_WIN then
        WINDOWS.BEGIN_UPDATE( F );									--| SE METTRE EN MISE A JOUR
        declare
          EDITCLIP		: TE_HDL		:= EDIT_OF( F );						--| EDITEUR DU PRESSE-PAPIER
        begin
          if EDITCLIP /= null then									--| IL Y A DU TEXTE DANS LE CLIPBOARD
            CADRE_PORT_FEN.BOT_RIGHT:= CADRE_PORT_FEN.BOT_RIGHT - (SCROLLER_WIDTH+1,SCROLLER_WIDTH+1);		--| ENLEVER LA ZONE DES BARRES
            ERASE_RECT( CADRE_PORT_FEN );								--| NETTOYER LE PORTRECT AVANT DESSIN
            TE_UPDATE ( EDITCLIP.all.all.E.VIEW_RECT, EDITCLIP );						--| METTRE A JOUR CE TEXTE
          end if;
        end;
        END_UPDATE( F );										--| FIN DE MISE A JOUR
      end if;
    end UPDATE_WINDOW;
  end if;

end	MAJ_WINDOW;


--______________________________________________________________________________________________________________________

	procedure			RETAILLE			( F :WINDOW; EVT :EVENT_RECORD ) is

  WPORT			: GRAF_PORT	:= PORT_OF ( F );						--| PORT DE LA FENETRE
  PORT_RECT		: RECT		:= WPORT.all.all.O.PORT_RECT;					--| PORT_RECT INITIAL
  LIMITS			: RECT		:= ((50,50), WPORT.all.all.O.PORT_BITS.BOUNDS.BOT_RIGHT);		--| LIMITES INFERIEURES ET SUPERIEURES DE RETAILLE
  SIZESPT			: POINT;
begin
  SELECT_ORIGINE( F );										--| HILITE L'ICONE ORIGINE S'IL Y EN A UNE ( REPERTOIRE)
  SELECT_WINDOW( F );										--| LOT 6N : DEVANT, ALLUMEE ET ACTIVEE (BRING_TO_FRONT NE LE FAIT PLUS)
  SIZESPT := GROW_WINDOW( F, EVT.WHERE, LIMITS );								--| SUIVRE LA MANOEUVRE D'AGRANDISSEMENT DE LA FENETRE

  declare
    GENRE_FEN		: WIN_TYPE	:= TYPE_OF ( F );
    RECT_RETAILLE		: RECT		:= ( PORT_RECT.BOT_RIGHT - (SCROLLER_WIDTH +1,SCROLLER_WIDTH +1),
					     PORT_RECT.BOT_RIGHT );
    SAVE_PORT		: GRAF_PORT	:= GET_PORT;						--| CONSERVER LE PORT COURANT 
  begin
    if GENRE_FEN = FOLDER_WIN then									--| POUR UNE  REPERTOIRE
      declare
        HBARREHORIZ		: CONTROL	:= CONTROL_LIST_OF( F );						--| POINTER LE CONTROL DE BARRE HORIZONTALE
        HBARREVERTIC	: CONTROL	:= NEXT_OF( HBARREHORIZ );						--| POINTER LE CONTROL DE BARRE VERTICALE
      begin
        SET_PORT( WPORT );										--| PASSER AU PORT  POUR L'INVALIDATION DES BARRES
        HIDE_CONTROL( HBARREHORIZ );									--| CACHER L'ANCIENNE BARRE DE DEFILEMENT HORIZONTAL (CE QUI ACCUMULE LE RECTANGLE POUR MISE A JOUR)
        HIDE_CONTROL( HBARREVERTIC );									--| CACHER L'ANCIENNE BARRE DE DEFILEMENT VERTICAL (CE QUI ACCUMULE LE RECTANGLE POUR MISE A JOUR)
        INVAL_RECT ( RECT_RETAILLE );									--| INVALIDER L'ANCIEN CARRE DE RETAILLE
        SIZE_WINDOW( F, SIZESPT, TRUE );								--| REDESSINER LA FENETRE A LA NOUVELLE TAILLE
        declare
          PR		: RECT		:= WPORT.all.all.O.PORT_RECT;					--| PORT_RECT APRES RETAILLE (IL ETAIT LU AVANT SIZE_WINDOW :
												--| LES BARRES GARDAIENT L'ANCIENNE TAILLE)
          procedure PLACE ( BARRE :CONTROL; VERTICALE :BOOLEAN ) is						--| REDIMENSIONNER ET DEPLACER UNE BARRE CACHEE, PUIS
            R	: RECT	:= CADRE_BARRE( PR, VERTICALE );						--| INVALIDER SA PLACE POUR QUE LA MISE A JOUR LA TRACE
          begin
            SIZE_CONTROL( BARRE, R.BOT_RIGHT.H - R.TOP_LEFT.H, R.BOT_RIGHT.V - R.TOP_LEFT.V );
            MOVE_CONTROL( BARRE, R.TOP_LEFT );
            INVAL_RECT  ( R );
          end PLACE;
        begin
          PLACE( HBARREHORIZ,  FALSE );
          PLACE( HBARREVERTIC, TRUE );
          RECT_RETAILLE := ( PR.BOT_RIGHT - (SCROLLER_WIDTH +1,SCROLLER_WIDTH +1), PR.BOT_RIGHT);
          INVAL_RECT( RECT_RETAILLE );									--| INVALIDER LE NOUVEAU CARRE DE RETAILLE
        end;
      end;
      
    elsif GENRE_FEN = CLIP_WIN then
      SIZE_WINDOW( F, SIZESPT, TRUE );									--| REDESSINER LA FENETRE A LA NOUVELLE TAILLE
    end if;
    SET_PORT( SAVE_PORT );										--| RESTAURER LE PORT ANTERIEUR APRES LES INVALIDATIONS
  end;
  REPORTE_PORTRECT( F );

end	RETAILLE;


--______________________________________________________________________________________________________________________

	procedure			EXEC_COMMANDE			( RM :MENUS.COORD ) is

   F			: WINDOW;
   ELTMENU		: ELT_MENU_BUREAU		:= ELT_MENU_BUREAU'VAL( RM.MI );
   use MENUS, TEXT_EDIT;
begin
  SET_EVENT_MASK( EVERY_EVENT - MOUSE_MOVE - KEY_UP );							--| INTERDIRE LE POSTAGE DES DEPLACEMENTS DE SOURIS LA OU ILS SONT INUTILES
  declare
    ACTIVE_TE_HDL		: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
  begin
    if ( (ACTIVE_TE_HDL /= null)									--| S'IL Y A UN TEXTE EN EDITION
         and ( (ELTMENU /= MENU_EDITION)								--| ET QUE SOIT ON EST PAS DANS LE MENU EDITION (PAS UNDO, CUT, COPY, PASTE, ERASE)
               or (RM.LI = ELT_MENU_EDITION'POS( MONTRE_PRESSE_PAPIER )))) then					--| OU ON DEMANDE LE PRESSE PAPIER
            if (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then FIN_EDITION_NOM;				--| IL Y A UN NOM D'ELEMENT EN EDITION, TERMINER CETTE EDITION
            else TE_DEACTIVATE( ACTIVE_TE_HDL ); ACTIVE_TE_HDL := null;					--| IL Y A UN CHAMP COMMENTAIRE D'INFORMATION, LE DESACTIVER
            end if;
    end if;
  end; 
        
  case ELTMENU is

  when MENU_FICHIER =>
    declare
      ELTLIGNE		: ELT_MENU_FICHIER		:= ELT_MENU_FICHIER'VAL( RM.LI );
    begin
      case ELTLIGNE is
      when NOUVEAU_DOSSIER	=> CREE_NOUVEAU_DOSSIER;
      when OUVRIR		=>
        declare
          CL		: FLIST		:= CUR_LIST; 
        begin OPEN_ELEMENTS( CL ); end;
          F := FRONT_WINDOW;
          if F /= NO_WINDOW then									--| SI A LA SUITE DES OUVERTURES IL Y A UNE FERMABLE
            if HILITED( F ) then
              ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( FERMER ) ); 					--| AUTORISER LE MENU QUI POUVAIT ETRE INTERDIT
            end if;
          end if;
       when FERMER		=>
           F := FRONT_WINDOW; 
           EXEC_FERMETURE( F, TRUE );
       when INFO			=> DO_LIRE_INFOS;
       when DUPLIQUER		=> MOVES.DUPLIQUE_ELEMENTS;
       when REMETTRE		=> MOVES.DEPLACE_ELEMENTS( NO_WINDOW, NO_WINDOW, (0, 0), (0, 0), A_L_ORIGINE => TRUE );	--| LOT 5H
       when RECHERCHER		=> null;
       when FORMAT_IMPRESSION		=> null;
       when IMPRIMER		=> IMPRIME_ELEMENTS( CUR_LIST );						--| LOT 4C
       when others			=> null;
       end case;
     end;

  when MENU_EDITION =>
    declare
      ELTLIGNE		: ELT_MENU_EDITION		:= ELT_MENU_EDITION'VAL( RM.LI );
    begin
      case ELTLIGNE is
      when ANNULER			=> TRAITE_CMD_ANNULER;
      when COUPER			=> TRAITE_CMD_COUPER;
      when COPIER			=> TRAITE_CMD_COPIER;
      when COLLER			=> TRAITE_CMD_COLLER;
      when EFFACER			=> TRAITE_CMD_EFFACER;
      when TOUT_SELECTIONNER		=> TRAITE_CMD_TOUT_SELECTIONNER;
      when MONTRE_PRESSE_PAPIER	=> TRAITE_CMD_MONTRE_PRESSE_PAPIER;
      when others			=> null;
      end case;
    end;

  when MENU_RANGEMENT =>
    declare
      ELTLIGNE		: ELT_MENU_RANGEMENT	:= ELT_MENU_RANGEMENT'VAL( RM.LI );
    begin
      case ELTLIGNE is
      when RANGE_WINDOW		=> TRAITE_CMD_RANGER;
      when VIDE_CORBEILLE		=> TRAITE_CMD_VIDE_CORBEILLE;
      when EJECTER			=> TRAITE_CMD_EJECTER;
      when INITIALISER		=> TRAITE_CMD_INITIALISER;
      when REDEMARRER		=> TRAITE_CMD_REDEMARRER;
      when ETEINDRE			=> TRAITE_CMD_ETEINDRE;
      when others			=> null;
      end case;
    end;

  when others=> null;
  end case;
  HILITE_MENU( 0 );											--| ETEINDRE LE MENU
  SET_EVENT_MASK( EVERY_EVENT - KEY_UP );								--| AUTORISER LE POSTAGE DES DEPLACEMENTS DE SOURIS LA OU ILS SONT UTILES

end	EXEC_COMMANDE;
	--------------------------------------------------------------------------------------------------------------

--______________________________________________________________________________________________________________________

	procedure			FINDER			is					--| PROCEDURE D ENTREE DU FINDER LANCEE PAR GO

  use SYSTEM, NOYAU, DRAW, EVENTS, MENUS, TEXT_EDIT, FILES;
   
  SCRAPSTR	: constant STRING	:= "Presse-papier";
  VERSION_CATALOGUE_VUE	: NATURAL			:= 0;							--| LOT 5E : LA DERNIERE VERSION DU CATALOGUE RELUE

  function REPRISE ( NOM :STRING ) return BOOLEAN is							--| UNE EXCEPTION A INTERROMPU LE TRAITEMENT D'UN EVENEMENT : COMME
    STOP		: constant ICON_HDL		:= GET_ICON( TOOL_UTILS.ALERT_ICON_ID );			--| LE "SORRY, A SYSTEM ERROR OCCURRED" DU MACINTOSH, UNE ALERTE
    DLG		: DIALOGS.DIALOG;									--| PROPOSE DE REPRENDRE (OK) OU D'ARRETER (ANNULER, L'EXCEPTION
    ITEM		: DIALOGS.ITEM_NUM;									--| REMONTE ALORS JUSQU'A SYSTEME COMME AVANT)
  begin
    PUT_LINE( "BUREAU : EXCEPTION " & NOM );								--| TRACE DANS LA CONSOLE
    GLOBALES.CARET_MENU_STOPPED := FALSE;								--| L'EXCEPTION A PU SURVENIR DANS UN MENU
    HILITE_MENU( 0 );
    SET_PORT( GET_W_MGR_PORT );
    DIALOGS.PARAM_TEXT( "Une erreur syst" & E_GRAVE & "me s'est produite (" & NOM & "). OK : reprendre ; Annuler : arr" & E_CIRC & "ter." );
    DLG := DIALOGS.GET_NEW_DIALOG( -2 );
    DIALOGS.DRAW_DIALOG( DLG );
    PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), STOP );
    ITEM := DIALOGS.MODAL_DIALOG( DLG );
    DIALOGS.DISPOSE_DIALOG( DLG );
    SET_PORT( GET_W_MGR_PORT );
    return DIALOGS."="( ITEM, DIALOGS.OK );
  end REPRISE;


  function NOM_EXCEPTION ( R :SEGMENT_LOADER.LAUNCH_RESULT ) return STRING is
    use SEGMENT_LOADER;
  begin
    case R is
    when CONSTRAINT_ERROR_RAISED => return "CONSTRAINT_ERROR";
    when PROGRAM_ERROR_RAISED    => return "PROGRAM_ERROR";
    when STORAGE_ERROR_RAISED    => return "STORAGE_ERROR";
    when TASKING_ERROR_RAISED    => return "TASKING_ERROR";
    when others                  => return "une exception";
    end case;
  end NOM_EXCEPTION;


  procedure ALERTE is
    INUTILE	: DIALOGS.ITEM_ID		:= DIALOGS.STOP_ALERT( -1 );
  begin
    null;
  end ALERTE;


  procedure LANCE_APPLICATION is									--| LOT 5A : LAUNCH MET L'APPLICATION AU PREMIER PLAN
    NOM			: constant STRING		:= NOM_A_LANCER.S( 1 .. NATURAL( NOM_A_LANCER.LEN ) );	--| ET REVIENT AUSSITOT ; LE BUREAU CONTINUE, EN
    R			: SEGMENT_LOADER.LAUNCH_RESULT;							--| ARRIERE-PLAN (SET_FRONT_PROGRAM LUI ENVOIE
    use SEGMENT_LOADER;											--| EN_ARRIERE_PLAN). SEULS LES ECHECS DU LANCEMENT
  begin													--| SONT SIGNALES ICI ; LA FIN DU PROGRAMME L'EST PAR
    LANCEMENT_DEMANDE := FALSE;										--| RELEVE_PROGRAMMES_TERMINES
    begin
      SET_APP_FILES( MESSAGE_A_TRANSMETTRE, DOCUMENTS_A_OUVRIR( 1 .. NB_DOCUMENTS ) );			--| LES DOCUMENTS OUVERTS, OU A IMPRIMER (LOT 4C),
      MESSAGE_A_TRANSMETTRE := APP_OPEN;								--| AVEC ELLE (AUCUN SI L'ON A
      NB_DOCUMENTS := 0;										--| OUVERT L'APPLICATION ELLE-MEME)
      R := LAUNCH( NOM, DOSSIER_A_LANCER );
    exception
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR =>			--| FICHIER APPL ILLISIBLE
        R := LOAD_FAILED;
    end;

    case R is
    when LOAD_FAILED =>
      DIALOGS.PARAM_TEXT( "L'application " & NOM & " n'a pas pu " & E_CIRC & "tre charg" & E_AIGU & "e (voir la console)." );
      ALERTE;
    when NOT_ENOUGH_MEMORY =>
      DIALOGS.PARAM_TEXT( "Pas assez de m" & E_AIGU & "moire pour lancer l'application " & NOM & "." );
      ALERTE;
    when others =>
      null;
    end case;
  end LANCE_APPLICATION;


  procedure MAJ_ACCESSOIRES is									--| LOT 5C : LES APPLICATIONS DU DOSSIER "Accessoires"
    RACINE			: FOLDER;								--| A LA RACINE DU VOLUME DE DEMARRAGE SONT LES
    DOSSIER			: FOLDER			:= NO_FOLDER;				--| ACCESSOIRES DE BUREAU, MONTRES PAR ORDRE ALPHA-
    NOMS				: GLOBALES.LISTE_ACCESSOIRES;						--| BETIQUE AU MENU PLUME DE TOUS LES PROGRAMMES ; SI
    NB				: NATURAL			:= 0;					--| LA LISTE A CHANGE, LES GLOBALES SONT MISES A JOUR
    I				: POSITIVE		:= 1;					--| ET LA BARRE RETRACEE (LE MENU EST REFAIT PAR
    CI				: CATINFO;							--| DRAW_MENU_BAR)
    CHANGE			: BOOLEAN;

    function NOM_DE ( N :FILNAM ) return STRING is
    begin
      return N.S( 1 .. NATURAL( N.LEN ) );
    end NOM_DE;

  begin
    if BOOT_VOL = NO_VOLUME or else GET_VOL_INFO( BOOT_VOL ).FLAGS( IS_OFFLINE ) then
      return;
    end if;
    RACINE := ROOT_FOLDER( BOOT_VOL );
    loop											--| LE DOSSIER, S'IL EXISTE
      begin
        CI := GET_CAT_INFO( ":", RACINE, I );
      exception
        when IO_EXCEPTIONS.END_ERROR => exit;
      end;
      if CI.ELTTYPE = FOLDER_ELT and then NOM_DE( CI.NAME ) = "Accessoires" then
        DOSSIER := ACCESS_FOLDER( ":Accessoires", RACINE );
        exit;
      end if;
      I := I + 1;
    end loop;

    if DOSSIER /= NO_FOLDER then								--| SES APPLICATIONS (NI SOUS-DOSSIERS, NI PARTIES
      I := 1;										--| RESSOURCES)
      loop
        begin
          CI := GET_CAT_INFO( ":", DOSSIER, I );
        exception
          when IO_EXCEPTIONS.END_ERROR => exit;
        end;
        if CI.ELTTYPE = FILE_ELT and then CI.NAME.LEN > 0 and then CI.NAME.S( 1 ) /= '#' then
          declare
            FI			: FINFO;
            J			: NATURAL;
          begin
            GET_F_INFO( ":" & NOM_DE( CI.NAME ), DOSSIER, FI );
            if FI.FILETYPE = "APPL" and NB < NOMS'LAST then				--| INSERTION A SA PLACE ALPHABETIQUE
              J := NB;
              while J > 0 and then NOM_DE( NOMS( J ) ) > NOM_DE( CI.NAME ) loop
                NOMS( J + 1 ) := NOMS( J );
                J := J - 1;
              end loop;
              NOMS( J + 1 ) := CI.NAME;
              NB := NB + 1;
            end if;
          end;
        end if;
        I := I + 1;
      end loop;
    end if;

    CHANGE := NB /= GLOBALES.NB_ACCESSOIRES;
    for K in 1 .. NB loop
      exit when CHANGE;
      CHANGE := NOM_DE( NOMS( K ) ) /= NOM_DE( GLOBALES.ACCESSOIRES( K ) );
    end loop;
    GLOBALES.DOSSIER_ACCESSOIRES := DOSSIER;						--| (LE DOSSIER PEUT AVOIR ETE RECREE)
    if CHANGE then
      GLOBALES.ACCESSOIRES( 1 .. NB ) := NOMS( 1 .. NB );
      GLOBALES.NB_ACCESSOIRES := NB;
      GLOBALES.VERSION_ACCESSOIRES := GLOBALES.VERSION_ACCESSOIRES + 1;
      DRAW_MENU_BAR;
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => null;				--| VOLUME ILLISIBLE : LISTE INCHANGEE
  end MAJ_ACCESSOIRES;


  procedure RELEVE_PROGRAMMES_TERMINES is								--| LOT 5A : APRES CHAQUE EVENEMENT, LES PROGRAMMES
    NOM			: FILNAM;										--| TERMINES SONT LIBERES (GET_EXITED) ; CEUX QUI SE
    R			: SEGMENT_LOADER.LAUNCH_RESULT;							--| SONT ARRETES SUR UNE EXCEPTION SONT SIGNALES
    TROUVE		: BOOLEAN;
    use SEGMENT_LOADER;
  begin
    loop
      GET_EXITED( NOM, R, TROUVE );
      exit when not TROUVE;
      if R /= NORMAL_EXIT then
        DIALOGS.PARAM_TEXT( "L'application " & NOM.S( 1 .. NATURAL( NOM.LEN ) ) & " s'est arr" & E_CIRC & "t" & E_AIGU
                            & "e sur " & NOM_EXCEPTION( R ) & "." );
        ALERTE;
      end if;
    end loop;
  end RELEVE_PROGRAMMES_TERMINES;


  procedure VERIFIE_ARRET is										--| LOT 5B, 5F : ETEINDRE DEMANDE LEUR FIN AUX PROGRAMMES
    use CALENDAR;											--| UN PAR UN (STOP_EVENT), CHACUN PASSANT D'ABORD DEVANT,
    SUIVANT	: NATURAL	:= 0;									--| COMME LE QUIT DE MULTIFINDER : IL PEUT POSER SA
    ITEM	: DIALOGS.ITEM_NUM;										--| QUESTION ("ENREGISTRER ?"). QUAND IL N'Y EN A PLUS,
    DLG		: DIALOGS.DIALOG;									--| L'ARRET SE FAIT. UN REFUS (CANCEL_SHUTDOWN) FAIT
												--| RENONCER A ETEINDRE. UN PROGRAMME QUI NE FINIT PAS
    procedure RENONCE is										--| APRES ATTENTE_ARRET, HORS D'UN DIALOGUE, EST NOMME :
    begin												--| OK IMPOSE SA FIN, ANNULER RENONCE A ETEINDRE
      for I in GLOBALES.PROGRAMMES'RANGE loop
        if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then
          GLOBALES.GLOBS( GADR( GLOBALES.PROGRAMMES( I ).T ) ).all.ARRET_DEMANDE := FALSE;
        end if;
      end loop;
      ARRET_EN_ATTENTE      := FALSE;
      ARRET_DE              := NOYAU.NO_TSK;
      GLOBALES.ARRET_REFUSE := FALSE;
    end RENONCE;

    function FICHE_DE ( T :NOYAU.TSK ) return NATURAL is							--| LE PROGRAMME DE LA TACHE T S'IL TOURNE ENCORE, SINON 0
    begin
      for I in GLOBALES.PROGRAMMES'RANGE loop
        if GLOBALES.PROGRAMMES( I ).T = T then
          return I;
        end if;
      end loop;
      return 0;
    end FICHE_DE;

  begin
    if GLOBALES.ARRET_REFUSE then									--| LE PROGRAMME INTERROGE REFUSE : IL RESTE DEVANT
      RENONCE;
      return;
    end if;
    if ARRET_DE = NOYAU.NO_TSK or else FICHE_DE( ARRET_DE ) = 0 then						--| LE PREMIER, OU LE PROGRAMME INTERROGE A FINI : AU
      for I in GLOBALES.PROGRAMMES'RANGE loop								--| SUIVANT
        if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then
          SUIVANT := I;
          exit;
        end if;
      end loop;
      if SUIVANT = 0 then
        ARRET_EN_ATTENTE := FALSE;
        ARRET_DE         := NOYAU.NO_TSK;
        CLEANUP_CMDS.TRAITE_CMD_ETEINDRE;
      else
        ARRET_DE := GLOBALES.PROGRAMMES( SUIVANT ).T;
        SEGMENT_LOADER.SET_FRONT_PROGRAM( ARRET_DE );							--| DEVANT, POUR POUVOIR S'ADRESSER A L'UTILISATEUR
        GLOBALES.GLOBS( GADR( ARRET_DE ) ).all.ARRET_DEMANDE := TRUE;
        DEBUT_ATTENTE := CALENDAR.CLOCK;
      end if;
    elsif GLOBALES.GLOBS( GADR( ARRET_DE ) ).all.EN_DIALOGUE > 0 then						--| IL INTERROGE L'UTILISATEUR (OU UN DIALOGUE ETAIT DEJA
      DEBUT_ATTENTE := CALENDAR.CLOCK;									--| OUVERT : LA DEMANDE ATTEND) : CE TEMPS NE COMPTE PAS
    elsif CALENDAR.CLOCK - DEBUT_ATTENTE > ATTENTE_ARRET then
      declare
        P		: constant NATURAL	:= FICHE_DE( ARRET_DE );
      begin
        SEGMENT_LOADER.SET_FRONT_PROGRAM( GLOBALES.FINDER_TSK );						--| LE BUREAU DEVANT POUR SA QUESTION
        DIALOGS.PARAM_TEXT( GLOBALES.PROGRAMMES( P ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( P ).NOM.LEN ) )
                            & " ne s'est pas termin" & E_AIGU & ". OK : forcer sa fin. Annuler : ne pas " & E_AIGU & "teindre." );
        SET_PORT( GET_W_MGR_PORT );
        DLG := DIALOGS.GET_NEW_DIALOG( -2 );
        DIALOGS.DRAW_DIALOG( DLG );
        PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );
        ITEM := DIALOGS.MODAL_DIALOG( DLG );
        DIALOGS.DISPOSE_DIALOG( DLG );
      end;
      if DIALOGS."="( ITEM, DIALOGS.OK ) and then FICHE_DE( ARRET_DE ) /= 0 then
        GLOBALES.GLOBS( GADR( ARRET_DE ) ).all.FIN_FORCEE := TRUE;						--| A SON PROCHAIN GET_NEXT_EVENT
        DEBUT_ATTENTE := CALENDAR.CLOCK;
      elsif not DIALOGS."="( ITEM, DIALOGS.OK ) then
        RENONCE;
      end if;
    end if;
  end VERIFIE_ARRET;


  procedure SIGNALE_ORPHELIN is									--| UN DOCUMENT DONT AUCUN VOLUME MONTE NE CONTIENT
    NOM			: constant STRING		:= NOM_ORPHELIN.S( 1 .. NATURAL( NOM_ORPHELIN.LEN ) );	--| LE CREATEUR
  begin
    DOCUMENT_ORPHELIN := FALSE;
    DIALOGS.PARAM_TEXT( "Impossible d'ouvrir le document """ & NOM & """ : son application est introuvable." );
    declare
      INUTILE	: DIALOGS.ITEM_ID		:= DIALOGS.STOP_ALERT( -1 );
    begin
      null;
    end;
  end SIGNALE_ORPHELIN;

  procedure SIGNALE_TAILLE_REFUSEE is									--| LOT 6K : SET_APP_MEMORY_SIZE REFUSE DE CHANGER LA TAILLE
    NOM			: constant STRING		:= NOM_REFUSE.S( 1 .. NATURAL( NOM_REFUSE.LEN ) );	--| D'UN PROGRAMME EN COURS ; LE BUREAU NE DISAIT RIEN
  begin
    TAILLE_REFUSEE := FALSE;
    DIALOGS.PARAM_TEXT( "La taille m" & E_AIGU & "moire de """ & NOM & """ ne peut pas " & E_CIRC & "tre chang" & E_AIGU
                        & "e tant que l'application est ouverte." );
    declare
      INUTILE	: DIALOGS.ITEM_ID		:= DIALOGS.STOP_ALERT( -1 );
    begin
      null;
    end;
  end SIGNALE_TAILLE_REFUSEE;

begin

  declare
    T		: NOYAU.TSK	:= NOYAU.CUR_TSK;							--| PRENDRE LA TACHE COURANTE (CELLE QUI EXECUTE LE FINDER)
  begin
    GLOBALES.FINDER_TSK 	:= T;									--| LA TACHE FINDER EST CELLE CI
    GLOBALES.INTERACTIVE_TSK  := T;									--| LA TACHE INTERACTIVE ACTUELLE EST CELLE DU BUREAU
    GLOBALES.INTERACTABLES	:=  NOYAU.NO_TSK;									--| LOT 5A : LA CHAINE NE TIENT QUE LES PROGRAMMES EN ARRIERE-PLAN
    NOYAU.SET_GADR( T, FINDER_GLOBS'ADDRESS );								--| NE PAS OUBLIER LES GLOBALES AVANT TOUT APPEL LES UTILISANT (POTENTIELLEMENT TOUT APPEL SYSTEME)
    SET_MENU_BAR( DESK_MBAR );									--| SA BARRE DES MENUS EST DANS SES GLOBALES (LOT 5B)
  end;

  declare												--| ON MET ENPLACE LES PILOTES ICI LE NOYAU ETANT DEMARRE LORS DE NOYAU.GO / FINDER
    NB_DRIVERS	: SHORT		:= RESOURCES.COUNT_RESOURCES( ('D','R','V','R') );			--| COMPTER LES PILOTES
    DRVR		: DEVICES.DRIVER;
    RES_H		: MEMORY.HDL;
    ID		: SHORT;
    RTYP		: TYPES.RES_TYPE;
    NAME		: STRING( 1 .. 32 );
  begin

    for I in 1..NB_DRIVERS loop									--| POUR CHAQUE PILOTE
      RES_H := RESOURCES.GET_IND_RESOURCE( ('D','R','V','R'), I );						--| CHERCHER SA RESSOURCE
      RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );							--| PRENDRE SON ID
      DEVICES.OPEN_DRIVER( DRVR, ID );									--| OUVRIR LE PILOTE
    end loop;
    
  end;

  SET_EVENT_MASK( EVERY_EVENT - KEY_UP );								--| TOUS LES EVENEMENTS SAUF LES REMONTEES DE TOUCHE
  SET_PORT ( GET_W_MGR_PORT );									--| PASSER AU PORT DES FENETRES
  TEXT_FONT( FONTS.STANDARD_FONT'POS ( FONTS.GENEVA ) );							--| PASSER A CELLE GENEVA
  TEXT_SIZE( 9 );											--| TAILLE 9 PTS
      
  LISTS.DO_DRAW( DESKTOP_LIST );									--| DESSINER LA LISTE DU BUREAU (INITIALISEE AU CORPS DU PACKAGE LISTS)
  declare
    IBEAM		: CURS_HDL	:= TOOL_UTILS.GET_CURSOR( TOOL_UTILS.IBEAM_CURSOR_ID );			--| ON AURA BESOIN DU CURSEUR D'INSERTION TEXTE POUR L EDITION DES NOMS PAR EXEMPLE
    EVT		: EVENT_RECORD;									--| POUR STOCKER L'EVENEMENT EN COURS DE TRAITEMENT
  begin
    ARROW := TOOL_UTILS.GET_CURSOR( TOOL_UTILS.ARROW_CURSOR_ID );						--| ON AURA BESOIN DU CURSEUR FLECHE POUR LE COMMUTER

		--|-------------------------------------------------------------------

EVENT_LOOP:	--|		LA BOUCLE DE GESTION DES EVENEMENTS

    loop		--|-------------------------------------------------------------------
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	TRAITER LES EVENEMENTS

      GET_NEXT_EVENT( EVERY_EVENT - KEY_UP, EVT );							--| ALLER CHERCHER UN EVENEMENT (TOUT SAUF REMONTEE DE TOUCHE)

      TRAITEMENT:											--| LE TRAITEMENT D'UN EVENEMENT ; UNE EXCEPTION L'INTERROMPT
      begin											--| SANS ARRETER LE FINDER SI L'ON CHOISIT DE REPRENDRE
      case EVT.WHAT is										--| SUIVANT CE QUI SE TROUVE

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					BOUGE SOURIS
      when MOUSE_MOVE =>
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|			MODIFIER LE CURSEUR LORSQUE L'ON PASSE SUR UNE ZONE DE TEXTE ACTIVE
MOUSE_SURVOL_TEXT_EDIT:
        declare
          ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;					--| RATTRAPER LE TEXTEDIT ACTIF EVENTUEL (GLOBALE)
        begin
          if ACTIVE_TE_HDL /= null then									--| S'IL Y A UN EDITEUR DE TEXTE (NOM DE FICHIER/DOSSIER) CHAMP INFO...
            declare
              SAVE_PORT	: GRAF_PORT	:= GET_PORT;						--| CONSERVER LE PORT COURANT
            begin
              SET_PORT( ACTIVE_TE_HDL.all.all.E.IN_PORT );	 						--| PASSER AU PORT DE L'EDITEUR
              if PT_IN_RECT( GLOBAL_TO_LOCAL( EVT.WHERE ), ACTIVE_TE_HDL.all.all.E.DEST_RECT ) then			--| SI L'ON EST DANS LE RECTANGLE DE L'EDITEUR
                if ARROW_ON then									--| SI L'ON EST EN CURSEUR FLECHE
                  SET_CURSOR( IBEAM.all.all.O );								--| PASSER EN CURSEUR INSERTION
                  ARROW_ON := FALSE;									--| L'INDIQUER
                end if;
              else											--| SI L'ON EST HORS DU RECTANGLE DE L'EDITEUR
                if not ARROW_ON then									--| ON ETAIT EN CURSEUR INSERTION
                  SET_CURSOR( ARROW.all.all.O );								--| PASSER EN CURSEUR FLECHE
                  ARROW_ON := TRUE;									--| L'INDIQUER
                end if;
              end if;
              SET_PORT( SAVE_PORT );									--| REMETTRE LE PORT ANTERIEUR
            end;
          end if;
        end MOUSE_SURVOL_TEXT_EDIT;       

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					CLIC SOURIS
      when MOUSE_DOWN =>

        declare
          F	: WINDOW;
          LIEU	: WIN_ZONE;
        begin
          FIND_WINDOW( EVT.WHERE, F, LIEU );								--| ALLER CHERCHER UNE EVENTUELLE FENETRE TOUCHEE ET SA ZONE
                  
          if LIEU = IN_CLOSE then									--| CASE DE FERMETURE TOUCHEE
            EXEC_FERMETURE( F, FALSE, EVT.WHERE );							--| TRAITER LA FERMETURE AVEC SUIVI DU CLIQUE DE SOURIS (DIRECT=FALSE)
          else											--| UN TEMPS ASSEZ LONG PEUT S'ECOULER SANS PRISE D'EVENEMENTS
            SET_EVENT_MASK( EVERY_EVENT - MOUSE_MOVE - KEY_UP );						--| INTERDIRE LE POSTAGE DES DEPLACEMENTS DE SOURIS LA OU ILS SONT INUTILES
            if LIEU = IN_SYS_WIN then								--| LA FENETRE D'UN AUTRE PROGRAMME (LOT 5A) : RIEN,
              null;										--| GET_NEXT_EVENT A DEJA COMMUTE
            elsif LIEU = IN_MENU then
              EXEC_COMMANDE( MENU_SELECT( EVT.WHERE ) );							--| EXECUTER LA COMMANDE
            elsif LIEU = IN_DRAG then									--| BARRE DE TRACTION TOUCHEE
              SELECT_ORIGINE( F );									--| HILITE L'ICONE ORIGINE S'IL Y EN A UNE ( REPERTOIRE)
              declare
                RECT_LIMITE	: RECT	:= GET_W_MGR_PORT.all.all.O.PORT_RECT;					--| RECTANGLE LIMITE DE TIRAGE INIT A PORT_RECT DU GESTIONNAIRE FENETRES
              begin
                INSET_RECT( RECT_LIMITE, (4, 4) );							--| EVITER LE TIRAGE TROP PRES DES BORDS
                RECT_LIMITE.TOP_LEFT.V := RECT_LIMITE.TOP_LEFT.V + MENU_LINE_HEIGHT + 1;				--| EVITER LE TIRAGE DANS LA BARRE DE MENUS
                DRAG_WINDOW( F, EVT.WHERE, RECT_LIMITE );							--| TIRER LA FENETRE AVEC LA BARRE DE TRACTION DANS LES LIMITES
              end;
              REPORTE_PORTRECT( F );									--| CHANGER LE RECTANGLE PORT DE LA FENETRE
            elsif LIEU = IN_GROW then									--| CASE DE RETAILLE TOUCHEE
              RETAILLE( F, EVT );									--| FAIRE LA RETAILLE DE LA FENETRE
            else
              TRAITE_CLIC_CONTENU( LIEU, F, EVT );							--| TRAITER LE CLIC DANS LE CONTENU DE LA FENETRE F
            end if;
            SET_EVENT_MASK( EVERY_EVENT - KEY_UP );							--| REAUTORISER LE POSTAGE DES DEPLACEMENTS DE SOURIS
          end if;
        end;

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					REMONTEE BOUTON SOURIS
      when MOUSE_UP =>										--| REMONTEE DU BOUTON DE SOURIS
        MUPTIME := EVT.TIME; MUPLOC := EVT.WHERE;								--| CONSERVER LE TEMPS ET LE LIEU POUR GERER LES DOUBLES CLICS

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					TOUCHE ENFONCEE
      when KEY_DOWN =>										--| TOUCHE ENFONCEE
       if EVT.MODIF( ALT ) then									--| LE CARACTERE A ETE TAPE AVEC LA TOUCHE COMMANDE
          EXEC_COMMANDE( MENU_KEY( CHAR'VAL( EVT.VALUE mod 256 ) ) );						--| TRAITER LA COMMANDE
        else											--| CARACTERE NON COMMANDE
          if FINDER_GLOBS.ACTIVE_TE_HDL /= null then							--| IL Y A UN EDITEUR DE TEXTE
            if GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE then						--| SI C'EST UN EDITEUR DE NOM D'ELEMENT (FICHIER OU DOSSIER)
              SUIVI_ELEMENT_NAME_EDIT( CHAR'VAL( EVT.VALUE mod 256 ) );					--| SUIVRE
            else
              declare										--| LE CHAMP DE TAILLE MEMOIRE : DES CHIFFRES, L'EFFACEMENT
                C	: constant CHAR	:= CHAR'VAL( EVT.VALUE mod 256 );				--| ET LES FLECHES (LOT 4C)
              begin
                if C in '0' .. '9' or else CHAR'POS( C ) = 8 or else CHAR'POS( C ) = 127
                   or else CHAR'POS( C ) in 28 .. 31 then
                  TEXT_EDIT.TE_KEY( C, FINDER_GLOBS.ACTIVE_TE_HDL );
                end if;
              end;
            end if;
          end if;
        end if;
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					MISE A JOUR D'UNE ZONE ECRAN
      when UPDATE_EVENT =>
        MAJ_WINDOW( EVT );

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					ACTIVATION D'UNE FENETRE
      when ACTIVATE_EVENT =>
        if EVT.MODIF( ACTIVATION ) then
          ACTIVER( TO_WINDOW( EVT.MESSAGE ) );
        else DESACTIVER( TO_WINDOW( EVT.MESSAGE ) );
        end if;

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					MISE D'UN PROGRAMME EN ARRIERE PLAN
      when EN_ARRIERE_PLAN =>
        if FINDER_GLOBS.ACTIVE_TE_HDL /= null then							--| S'IL Y A DU TEXTE EN COURS D'EDITION
          TE_DEACTIVATE( FINDER_GLOBS.ACTIVE_TE_HDL );							--| DESACTIVER CELUI-CI
        end if;
        DESK_MBAR := GET_MENU_BAR;
        DESACTIVER( FRONT_WINDOW );

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	MISE D'UN PROGRAMME EN AVANT PLAN
      when EN_AVANT_PLAN =>
        if FINDER_GLOBS.ACTIVE_TE_HDL /= null then							--| S'IL Y A DU TEXTE EN COURS D'EDITION
          TE_ACTIVATE( FINDER_GLOBS.ACTIVE_TE_HDL );							--| ACTIVER CELUI-CI
        end if;
        SET_MENU_BAR( DESK_MBAR );									--| RESTAURER LA BARRE DE MENUS DU BUREAU
        DRAW_MENU_BAR;										--| RETRACER LA BARRE DE MENU (DU BUREAU)
        ACTIVER( FRONT_WINDOW );

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	INSERTION D'UN DISQUE
      when DISK_EVENT =>
        SET_EVENT_MASK( EVERY_EVENT - KEY_UP - MOUSE_MOVE );						--| INTERDIRE LE POSTAGE DES DEPLACEMENTS DE SOURIS
        declare
          P	: PERIPHERAL	:= FLOPPY_DRVR.FLOPPY_A;						--| LE LECTEUR EST DONNE PAR L'EVENEMENT (1 OU 2)
          VOL	: VOLUME;
        begin
          if EVT.VALUE = 2 then P := FLOPPY_DRVR.FLOPPY_B; end if;
          VOL := MOUNT( P );										--| TENTATIVE DE MONTAGE DU VOLUME
          if VOL = NO_VOLUME then									--| PAS DE VOLUME RENDU DONC ERREUR AU MONTAGE
            DISK_INIT.DI_BADMOUNT ( ( 50, 50 ), P );							--| ALLER PROPOSER L INITIALISATION DE LA PARTITION
            VOL := MOUNT( P );									--| RETENTER LE MONTAGE S IL Y A EU INITIALISATION
          end if;
          if VOL /= NO_VOLUME then									--| SI LE MONTAGE A MARCHE SUIVRE LES OPERATIONS BUREAU
            PERIPHERIQUES( VOL ) := P;									--| EN NOTANT LE LECTEUR
            POST_MOUNT( VOL );
          end if;
          SET_EVENT_MASK( EVERY_EVENT - KEY_UP );								--| AUTORISER LE POSTAGE DES DEPLACEMENTS DE SOURIS
        end;

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	AUTRES
      when others => null;

      end case;
      case EVT.WHAT is										--| LES ACCESSOIRES, APRES CE QUI A PU CHANGER LE
        when MOUSE_DOWN | KEY_DOWN | AUTO_KEY | DISK_EVENT | EN_AVANT_PLAN =>		--| DOSSIER Accessoires (LOT 5C)
          MAJ_ACCESSOIRES;
          MOVES.SUIT_CORBEILLE;									--| LOT 5H : PLEINE OU VIDE
        when others =>
          null;
      end case;
      if GLOBALES.ACCESSOIRE_DEMANDE /= 0 and not LANCEMENT_DEMANDE then			--| UN ACCESSOIRE CHOISI AU MENU PLUME, DANS
        if GLOBALES.ACCESSOIRE_DEMANDE <= GLOBALES.NB_ACCESSOIRES then			--| N'IMPORTE QUEL PROGRAMME : LE LANCER COMME
          NOM_A_LANCER      := GLOBALES.ACCESSOIRES( GLOBALES.ACCESSOIRE_DEMANDE );	--| UNE APPLICATION OUVERTE (S'IL TOURNE DEJA,
          DOSSIER_A_LANCER  := GLOBALES.DOSSIER_ACCESSOIRES;				--| LAUNCH LE MET AU PREMIER PLAN)
          NB_DOCUMENTS      := 0;
          LANCEMENT_DEMANDE := TRUE;
        end if;
        GLOBALES.ACCESSOIRE_DEMANDE := 0;
      end if;
      if GLOBALES.EJECTION_DEMANDEE /= NO_VOLUME then						--| LOT 5E : EJECTER DEMANDE PAR STANDARD FILE, DANS UN
        declare										--| PROGRAMME : FERMER LES FENETRES ET LE Desktop DU
          V		: constant VOLUME	:= GLOBALES.EJECTION_DEMANDEE;				--| VOLUME PUIS L'EJECTER, COMME LE MENU (SAUF LE VOLUME
        begin										--| DE DEMARRAGE)
          GLOBALES.EJECTION_DEMANDEE := NO_VOLUME;
          if V /= BOOT_VOL and then not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
            MOVES.EJECT_THROW_VOLUME( V, EJECT => TRUE, UNMOUNT => FALSE );
            MOVES.SUIT_CORBEILLE;
          end if;
        end;
      end if;
      if GLOBALES.VERSION_CATALOGUE /= VERSION_CATALOGUE_VUE then					--| LOT 5E : UN PROGRAMME A CHANGE LE CATALOGUE (UN
        VERSION_CATALOGUE_VUE := GLOBALES.VERSION_CATALOGUE;					--| DOCUMENT ENREGISTRE...) : RELIRE LES FENETRES
        LISTS.RELIT_FENETRES;									--| OUVERTES
        MOVES.SUIT_CORBEILLE;									--| LOT 5H : UN PROGRAMME A PU JETER OU VIDER
      end if;
      if LANCEMENT_DEMANDE then									--| UNE APPLICATION OUVERTE PENDANT CET EVENEMENT
        LANCE_APPLICATION;
      elsif DOCUMENT_ORPHELIN then									--| OU UN DOCUMENT SANS SON APPLICATION
        SIGNALE_ORPHELIN;
      end if;
      if TAILLE_REFUSEE then										--| LOT 6K : UNE TAILLE MEMOIRE REFUSEE PENDANT CET EVENEMENT
        SIGNALE_TAILLE_REFUSEE;
      end if;
      RELEVE_PROGRAMMES_TERMINES;								--| LES PROGRAMMES FINIS (LOT 5A)
      if ARRET_EN_ATTENTE then									--| ETEINDRE, EN ATTENTE DE LEUR FIN (LOT 5B)
        VERIFIE_ARRET;
      else
        GLOBALES.ARRET_REFUSE := FALSE;									--| LOT 5F : UN REFUS HORS D'UN ETEINDRE EST SANS EFFET
      end if;

      exception
        when CONSTRAINT_ERROR =>	if not REPRISE( "CONSTRAINT_ERROR" ) then raise; end if;
        when PROGRAM_ERROR =>		if not REPRISE( "PROGRAM_ERROR" )    then raise; end if;
        when STORAGE_ERROR =>		if not REPRISE( "STORAGE_ERROR" )    then raise; end if;
        when TASKING_ERROR =>		if not REPRISE( "TASKING_ERROR" )    then raise; end if;
        when others =>		if not REPRISE( "EXCEPTION" )        then raise; end if;
      end TRAITEMENT;

      exit when not ASM_CODE.INTERRUPTIONS_ON and ASM_CODE.HALTED;						--| INTERRUPTIONS COUPEES ET PROCESSEUR STOPPE

      TE_IDLE( FINDER_GLOBS.ACTIVE_TE_HDL );

    end loop EVENT_LOOP;
  end;

end	FINDER;


--______________________________________________________________________________________________________________________

	procedure			GO			is

  use SYSTEM;
  DESK_STR		: constant STRING	:= ('F','i','n','d','e','r');
  STK_SIZE		: SBYTES		:= FINDER_GLOBS.STK_SIZE;	
  HEAP_SIZE		: SBYTES		:= FINDER_GLOBS.MEM_SIZE - STK_SIZE;	
  STK_BASE		: SYSTEM.ADDRESS;
  function TO_ADDRESS	is new UNCHECKED_CONVERSION( ZONE, ADDRESS );					--| PAS TRES JOLI
begin
  NEW_ZONE( HEAP_SIZE, FINDER_GLOBS.STK_SIZE );								--| ALLOUER LA ZONE POUR LE BUREAU
  STK_BASE := OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( FINDER_GLOBS.MEM_SIZE ) );				--| ON POURRAIT EVITER LES CONVERSIONS ?
  NOYAU.GO( DESK_STR, HEAP_SIZE, STK_SIZE, STK_BASE, FINDER'ADDRESS );					--| LANCER LE FINDER
end GO;

--======================================================================================================================
end FINDER_CODE;
