--	Vincent MORIN		Universite de Bretagne Occidentale		2018-2025	Licence CC BY-SA 4.0
--	1	2	3	4	5	6	7	8	9	10	11	12


with TEXT_IO; use TEXT_IO;

with UNCHECKED_CONVERSION, SYSTEM, CALENDAR, IO_EXCEPTIONS;

with ASM_CODE;

with GLOBALES, TYPES, MEMORY, KALINDA;
use  GLOBALES, TYPES, MEMORY, KALINDA;

--======================================================================================================================

			package body		IDE_CODE

--======================================================================================================================

is


use RESOURCES, DRAW, FONTS, EVENTS, WINDOWS, CONTROLS, MENUS, TEXT_EDIT, TOOL_UTILS, FILES, DEVICES;

  IDE_GLOBS	: GLOBALES.PROG_TASK_GLOBS := (							--| ENREGISTREMENT DE GLOBALES DU FINDER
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

  MUPTIME			: CALENDAR.TIME;
  MUPLOC			: POINT;
  IBEAM			: CURS_HDL	:= TOOL_UTILS.GET_CURSOR( TOOL_UTILS.IBEAM_CURSOR_ID );
  ARROW			: DRAW.CURS_HDL	:= TOOL_UTILS.GET_CURSOR ( TOOL_UTILS.ARROW_CURSOR_ID );
  ARROW_ON		: BOOLEAN		:= TRUE;



				---------
	package			IDE_MENUS								--| LA BARRE EST CONSTITUEE A L ELABORATION DE CE PAQUETAGE
is				---------

  use MENUS;

  type ELTS_MENU_IDE		is ( NO_MENU0, NO_MENU1, NO_MENU2,
				     MENU_FICHIER, MENU_EDITION, MENU_PROJET ) ;

  type ELT_MENU_FICHIER		is ( RIEN_FM0, NOUVEAU_TEXTE, OUVRIR_TEXTE, FERME_TEXTE,
				     FM_SEPA1, FORMAT_IMPRESSION, IMPRIMER, FM_SEPA2, QUIT );

  type ELT_MENU_EDITION		is ( RIEN_EM0, ANNULER,
				     EM_SEPA2, COUPER, COPIER, COLLER, EFFACER, TOUT_SELECTIONNER,
				     EM_SEPA8, MONTRE_PRESSE_PAPIER );

  type ELT_MENU_PROJET		is ( RIEN_CM0, NEW_PROJET, OUVRIR_PROJET, ADD_FILES,
				     PM_SEPA1, FERME_PROJET );

  IDE_MENUBAR			: MBAR;								--| LA BARRE DES MENUS DU BUREAU
  M_FICHIER, M_EDITION, M_PROJET	: MENU;								--| LES MENUS DE LA BARRE DU BUREAU

  procedure DISPOSE_ALL_MENUS;									--| LIBERE TOUS LES MENUS

end	IDE_MENUS;
	---------

	package body IDE_MENUS is separate;

use IDE_MENUS;


			-------------
	procedure		DO_MOUSE_MOVE	( EVT :EVENT_RECORD )
  is			-------------
    ACTIVE_TE_HDL	: TE_HDL	renames IDE_GLOBS.ACTIVE_TE_HDL;					--| RATTRAPER LE TEXTEDIT ACTIF EVENTUEL (GLOBALE)
  begin
    if ACTIVE_TE_HDL /= null then									--| S'IL Y A UN EDITEUR DE TEXTE (NOM DE FICHIER/DOSSIER) CHAMP INFO...
      declare
        SAVE_PORT	: GRAF_PORT	:= GET_PORT;
      begin
        SET_PORT( ACTIVE_TE_HDL.all.all.E.IN_PORT );
        if PT_IN_RECT( GLOBAL_TO_LOCAL( EVT.WHERE ), ACTIVE_TE_HDL.all.all.E.DEST_RECT )
        then
	if ARROW_ON then  SET_CURSOR( IBEAM.all.all.O );   ARROW_ON := FALSE;  end if;
        else
	if not ARROW_ON then  SET_CURSOR( ARROW.all.all.O );   ARROW_ON := TRUE;  end if;
        end if;
        SET_PORT( SAVE_PORT );
      end;
    end if;

  end	DO_MOUSE_MOVE;
	-------------


			-------
	procedure		DO_MENU			( RM :MENUS.COORD )
  is			-------
  begin
    null;

  end	DO_MENU;
	-------


			-------------
	procedure		DO_MOUSE_DOWN	( EVT :EVENT_RECORD )
  is			-------------
    F	: WINDOW;
    LIEU	: WIN_ZONE;
  begin
    FIND_WINDOW( EVT.WHERE, F, LIEU );

    if LIEU = IN_CLOSE then
      null;
    else
      SET_EVENT_MASK( EVERY_EVENT - MOUSE_MOVE - KEY_UP );
      if LIEU = IN_MENU then
        DO_MENU( MENU_SELECT( EVT.WHERE ) );
        HILITE_MENU( 0 );

      elsif LIEU = IN_DRAG then
        null;
 --   elsif LIEU = IN_GROW then
 --             RETAILLE( F, EVT );
 --   else
 --             TRAITE_CLIC_CONTENU( LIEU, F, EVT );
      end if;
      SET_EVENT_MASK( EVERY_EVENT - KEY_UP );
    end if;

end	DO_MOUSE_DOWN;
	-------------


				---
	procedure			IDE
is				---								--| PROCEDURE D ENTREE LANCEE PAR GO

  use SYSTEM, NOYAU, DRAW, EVENTS, MENUS, TEXT_EDIT, FILES;

begin
			PREPARE_GLOBALES:
  declare
    T		: NOYAU.TSK	:= NOYAU.CUR_TSK;							--| PRENDRE LA TACHE COURANTE (CELLE QUI EXECUTE LE FINDER)
  begin
    GLOBALES.FINDER_TSK 	:= T;									--| LA TACHE FINDER EST CELLE CI
    GLOBALES.INTERACTIVE_TSK  := T;									--| LA TACHE INTERACTIVE ACTUELLE EST CELLE DU BUREAU
    GLOBALES.INTERACTABLES	:=  T;									--| C EST UNE DES TACHE AVEC LESQUELLES ON PEUT INTERAGIR
    NOYAU.SET_GADR( T, IDE_GLOBS'ADDRESS );								--| NE PAS OUBLIER LES GLOBALES AVANT TOUT APPEL LES UTILISANT (POTENTIELLEMENT TOUT APPEL SYSTEME)
  end	PREPARE_GLOBALES;

			LOAD_DRVRS:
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
    
  end	LOAD_DRVRS;


  SET_EVENT_MASK( EVERY_EVENT - KEY_UP );								--| TOUS LES EVENEMENTS SAUF LES REMONTEES DE TOUCHE
  SET_PORT ( GET_W_MGR_PORT );									--| PASSER AU PORT DES FENETRES
  TEXT_FONT( FONTS.STANDARD_FONT'POS ( FONTS.GENEVA ) );							--| PASSER A CELLE GENEVA
  TEXT_SIZE( 9 );											--| TAILLE 9 PTS
      
  declare
    IBEAM		: CURS_HDL	:= TOOL_UTILS.GET_CURSOR( TOOL_UTILS.IBEAM_CURSOR_ID );			--| ON AURA BESOIN DU CURSEUR D'INSERTION TEXTE POUR L EDITION DES NOMS PAR EXEMPLE
    EVT		: EVENT_RECORD;									--| POUR STOCKER L'EVENEMENT EN COURS DE TRAITEMENT
  begin
--    ARROW := TOOL_UTILS.GET_CURSOR ( TOOL_UTILS.ARROW_CURSOR_ID );						--| ON AURA BESOIN DU CURSEUR FLECHE POUR LE COMMUTER


--				==========
				EVENT_LOOP:
--				==========
    loop

      GET_NEXT_EVENT ( EVERY_EVENT - KEY_UP, EVT );							--| ALLER CHERCHER UN EVENEMENT (TOUT SAUF REMONTEE DE TOUCHE)

      case EVT.WHAT is										--| SUIVANT CE QUI SE TROUVE

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					BOUGE SOURIS
      when MOUSE_MOVE =>
null;
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|			MODIFIER LE CURSEUR LORSQUE L'ON PASSE SUR UNE ZONE DE TEXTE ACTIVE

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					CLIC SOURIS
      when MOUSE_DOWN	=> DO_MOUSE_DOWN( EVT );
      when MOUSE_UP		=> MUPTIME := EVT.TIME; MUPLOC := EVT.WHERE;								--| CONSERVER LE TEMPS ET LE LIEU POUR GERER LES DOUBLES CLICS

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					TOUCHE ENFONCEE
      when KEY_DOWN =>										--| TOUCHE ENFONCEE
null;
--       if EVT.MODIF( ALT ) then									--| LE CARACTERE A ETE TAPE AVEC LA TOUCHE COMMANDE
--          EXEC_COMMANDE( MENU_KEY( CHAR'VAL( EVT.VALUE ) ) );						--| TRAITER LA COMMANDE
--        else											--| CARACTERE NON COMMANDE
--          if FINDER_GLOBS.ACTIVE_TE_HDL /= null then							--| IL Y A UN EDITEUR DE TEXTE
--            if GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE then						--| SI C'EST UN EDITEUR DE NOM D'ELEMENT (FICHIER OU DOSSIER)
--              SUIVI_ELEMENT_NAME_EDIT( CHAR'VAL( EVT.VALUE ) );						--| SUIVRE
--            else
--              TEXT_EDIT.TE_KEY( CHAR'VAL( EVT.VALUE ), FINDER_GLOBS.ACTIVE_TE_HDL );				--| SI C'EST UN EDITEUR DE CHAMP INFO, TRAITER NORMALEMENT
--            end if;
--          end if;
--        end if;
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					MISE A JOUR D'UNE ZONE ECRAN
      when UPDATE_EVENT =>
null;--        MAJ_WINDOW( EVT );

--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|					ACTIVATION D'UNE FENETRE
      when ACTIVATE_EVENT =>
--        if EVT.MODIF( ACTIVATION ) then
--          ACTIVER( TO_WINDOW( EVT.MESSAGE ) );
--        else DESACTIVER( TO_WINDOW( EVT.MESSAGE ) );
--        end if;
null;
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	INSERTION D'UN DISQUE
      when DISK_EVENT =>
	null;
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	AUTRES
      when others => null;

      end case;

      exit when not ASM_CODE.INTERRUPTIONS_ON and ASM_CODE.HALTED;						--| INTERRUPTIONS COUPEES ET PROCESSEUR STOPPE

      TE_IDLE( IDE_GLOBS.ACTIVE_TE_HDL );

    end loop	EVENT_LOOP;
  end;

	---
end	IDE;
	---


				--
	procedure			GO
is				--

  use SYSTEM;
  DESK_STR		: constant STRING	:= ( 'I','d','e' );
  STK_SIZE		: SBYTES		:= IDE_GLOBS.STK_SIZE;
  HEAP_SIZE		: SBYTES		:= IDE_GLOBS.MEM_SIZE - STK_SIZE;
  STK_BASE		: SYSTEM.ADDRESS;
  function TO_ADDRESS	is new UNCHECKED_CONVERSION( ZONE, ADDRESS );					--| PAS TRES JOLI
begin
  NEW_ZONE( HEAP_SIZE, IDE_GLOBS.STK_SIZE );
  STK_BASE := OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( IDE_GLOBS.MEM_SIZE ) );				--| ON POURRAIT EVITER LES CONVERSIONS ?
  NOYAU.GO( DESK_STR, HEAP_SIZE, STK_SIZE, STK_BASE, IDE'ADDRESS );
end GO;

--======================================================================================================================
end	IDE_CODE;
