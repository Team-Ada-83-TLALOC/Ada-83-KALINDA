
with ASM_CODE;
separate( FINDER_CODE )
---======================================================================================================================

		package body		CLEANUP_CMDS			is

---======================================================================================================================

  use RESOURCES, MENUS, DIALOGS, FILES;


--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_VIDE_CORBEILLE
procedure TRAITE_CMD_VIDE_CORBEILLE is
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE DELTREE			
  procedure DELTREE ( FOLD :FOLDER; VALENCE :UBYTE ) is
  begin
    null;
-- FOR INDEX IN 1..VALENCE LOOP			--| BOUCLE DE DESTRUCTION
-- BEGIN
 -- DELETE( ":", FOLD, INDEX );				--| FAIRE LA DESTRUCTION
  -- EXCEPTION
 -- WHEN DIRNOTEMPTY =>				--| SI LA DESTRUCTION ACHOPPE SUR UN REPERTOIRE NON VIDE
    -- DECLARE
       -- CI	: CATINFO	:= GETCATINFO( ":", FOLD, INDEX );
     -- BEGIN
     -- DELTREE( CI.FOLD, CI.VALENCE );			--| DETRUIRE LES SOUS ELEMENTS
      -- DELETE( ":", FOLD );				--| DETRUIRE LE REPERTOIRE
      -- END;
    -- END;
    -- END LOOP;  
  end;
      
begin
         -- DECLARE
            -- STRHDL	: UNBOUNDED_STRING	:= UTILS.GETSTRING( "WANTEMPTYTRASH" );		--| PRENDRE LA RESSOURCE "STR_" (CHAÎNE "VOULEZ VOUS VIDER LA CORBEILLE")
            -- ITEMHIT	: ITEMNUM;
            -- D	: DIALOG;	
         -- BEGIN
            -- PARAMTEXT( TO_STRING(STRHDL), "", "", "" );			--| LA METTRE EN PARAMÈTRE ^0
            -- D:= GETDIALOG( "WANTEMPTYTRASH", BEHIND=> ECRAN);			--| DIALOGUE DE CONFIRMATION
            -- ITEMHIT:= MODALDIALOG;				--| GERER LE DIALOGUE
            -- DISPOSE( D );					--| ENLEVER LE DIALOGUE
         -- --    RELEASE( HANDLE(STRHDL) );				--| LIBERER LA CHAÎNE
            -- IF ITEMHIT = CANCEL THEN 
               -- RETURN; END IF;			--| ANNULATION
         -- END;
      -- 
         -- DECLARE
            -- SL	: SECTION	:= DESKTOPLIST.SEC;			--| PREMIER VOLUME DE LA LISTE BUREAU
         -- BEGIN
            -- WHILE SL.FOLD /= NOFOLDER LOOP				--| TANT QUE L'ON A DES VOLUMES (AVANT LA PARTIE CORBEILLE)
               -- DECLARE
                  -- VOL	: VOLUME	:= PARVOL( SL.FOLD );
                  -- TRASHFOLDER	: FOLDER	:= FOLDERNAMED( TRASHSTR, FOLDERBASE=> ROOTFOLDER( VOL ) ); 
                  -- CI	: CATINFO	:= GETCATINFO( ":", TRASHFOLDER );
               -- BEGIN
                  -- FOR INDEX IN 1..CI.VALENCE LOOP				--| BOUCLE DE DESTRUCTION
                     -- BEGIN DELETE( ":", TRASHFOLDER, INDEX );			--| FAIRE LA DESTRUCTION
                         -- EXCEPTION 
                           -- WHEN DIRNOTEMPTY =>				--| SI LA DESTRUCTION ACHOPPE SUR UN REPERTOIRE NON VIDE
                              -- CI:= GETCATINFO( ":", TRASHFOLDER, INDEX ); DELTREE( CI.FOLD, CI.VALENCE );	--| DETRUIRE LES SOUS ELEMENTS
                     -- END;
                  -- END LOOP;
                  -- FLUSH( VOL );				--| METTRE À JOUR LE VOLUME POUR CES MODIFICATIONS
               -- END;
               -- SL:= SL.NEXT;					--| POINTER LE SUIVANT
            -- END LOOP;
         -- END;
      -- 
         -- IF TRASHLIST /= NODESKLIST THEN				--| IL Y A UNE LISTE, DONC UNE FENÊTRE OUVERTE POUR LA CORBEILLE
            -- DECLARE SAVEPORT	: GRAFPORT	:= GETPORT;
            -- BEGIN
               -- SETPORT( TRASHLIST.DRAWPORT );				--| PASSER À CE PORT POUR LES EFFACEMENTS
               -- DECLARE
                   -- PROCEDURE FREE IS NEW UNCHECKED_DEALLOCATION( SECTIONRECORD, SECTION );
                  -- SEC	: SECTION	:= TRASHLIST.SEC;
                  -- NEXTSEC	: SECTION;
               -- BEGIN
                  -- WHILE SEC /= NULL LOOP				--| TANT QU'IL Y A DES MORCEAUX
                     -- NEXTSEC:= SEC.NEXT;				--| CONSERVER UN POINTEUR SUR LE MORCEAU SUIVANT EVENTUEL À DETRUIRE
                     -- DISPOSHANDLE( HANDLE(SEC.DFOLD) );			--| METTRE LE PREMIER MORCEAU À SA TAILLE MINIMALE
                     -- FREE( SEC );
                     -- SEC:= NEXTSEC;				--| POINTER LE SUIVANT
                  -- END LOOP;
               -- END;
               -- TRASHLIST.SEC:= NULL;				--| PLUS DE MORCEAU
               -- INVAL( PORTRECT( TRASHLIST.DRAWPORT ) );			--| INVALIDER LE RECTANGLE DU PORT CORBEILLE
               -- SETPORT( SAVEPORT );				--| RESTITUER LE PORT
            -- END;
         -- END IF;
  DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( VIDE_CORBEILLE ) );		--| ON NE PEUT PLUS VIDER LA CORBEILLE, C'EST FAIT
end TRAITE_CMD_VIDE_CORBEILLE;
--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_EJECTER
procedure TRAITE_CMD_EJECTER is
-- FW	: WINDOW	:= FRONTWINDOW; 
begin null;
      --|	EJECTION DU VOLUME DE LA FENÊTRE FRONTALE
         -- IF FW /= NO_WINDOW AND THEN HILITED(FW) AND THEN TYPEOF( FW ) = FOLDERWIN THEN		--| S'IL Y A UNE FRONTALE ACTIVE POUR UN REPERTOIRE
            -- MOVES.EJECTTHROWVOLUME( PARVOL( LISTOF( FW ).SEC.FOLD ), EJECT=> TRUE, UNMOUNT=> FALSE );	--| EJECTER, SANS LE DEMONTER, LE VOLUME ASSOCIE À LA FENÊTRE
         -- END IF;
      --|	EJECTION DES VOLUMES SELECTIONNES SUR LE BUREAU
         -- DECLARE
            -- SL	: SECTION	:= DESKTOPLIST.SEC;			--| POINTER LES MORCEAUX DE LA LISTE BUREAU
         -- BEGIN
            -- WHILE SL.FOLD /= NOFOLDER LOOP				--| PARCOURIR TOUS LES VOLUMES MONTES (QUI ONT LEUR PROPRE MORCEAU)
               -- IF SL.DFOLD.O.T(1).DI.FLAGS(SELECTED) THEN			--| S'IL EST SELECTIONNE
                  -- MOVES.EJECTTHROWVOLUME( PARVOL( SL.FOLD ), EJECT=> TRUE, UNMOUNT=> FALSE );	--| SIMPLEMENT EJECTER LE VOLUME
               -- END IF;
               -- SL:= SL.NEXT;					--| PASSER AU MORCEAU SUIVANT
            -- END LOOP;
         -- END;
end TRAITE_CMD_EJECTER;


--______________________________________________________________________________________________________________________

	procedure			FORMATTAGE			(VOL: VOLUME) is

  ATTN_EFFACE_STR		: constant STRING	:= "Toutes les donnees seront effacees, voulez vous initialiser ?";	--| MESSAGE
  DLG			: DIALOG;									--| POUR LES DIALOGUES
  ITEM_HIT		: ITEM_NUM	:= CANCEL;
  ICN_DSK			: ICON_HDL	:= GET_ICON ( TOOL_UTILS.DISK_ICON_ID );
begin

  PARAM_TEXT( ATTN_EFFACE_STR );									--| CHAINE MESSAGE
  DLG := GET_NEW_DIALOG( -2 );									--| DIALOGUE TEXTE EDIT OK
  DRAW_DIALOG( DLG );										--| DESSINER LE DIALOGUE
  PLOT_ICON  ( ( (H=> 20, V=> 10) , (H=> 52, V=> 42) ), ICN_DSK );						--| AJOUTER L ICONE DISQUE
  ITEM_HIT := MODAL_DIALOG( DLG );									--| PISTER LA REPONSE
  DISPOSE_DIALOG      ( DLG );									--| FINI AVEC CE DIALOGUE
  ICNS.DISPOS_HANDLE  ( ICN_DSK );									--| FINI AVEC L ICONE

  if ITEM_HIT = CANCEL then return; end if;


--  PARAM_TEXT( STR_HDL.all.all.T, "", "", "" );								--| LA METTRE EN PARAMÈTRE ^0
--  D := GET_NEW_DIALOG( "CAUTIONFORMAT" );			--| DIALOGUE DE CONFIRMATION
--  ITEM_HIT := MODAL_DIALOG;										--| GERER LE DIALOGUE
--  DISPOSE_DIALOG( D );					--| ENLEVER LE DIALOGUE
         -- IF ITEM_HIT = OK THEN				--| ANNULATION
            -- IF VOL /= NOVOLUME THEN MOVES.EJECTTHROWVOLUME( VOL, EJECT =>FALSE, UNMOUNT =>TRUE ); END IF;	--| SI LE VOLUME ETAIT DEJÀ MONTE, DEMONTER SANS EJECTION
            -- PACKS.DISKINIT.DIZERO( STREAMFILEACCESS( VOLPERIPHERAL( VOL ) ) );
            -- POSTMOUNT( VOL );
         -- END IF;
end;


--______________________________________________________________________________________________________________________

	procedure			TRAITE_CMD_INITIALISER			is

  FL	: FLIST	:= DESKTOP_LIST;
begin
  while PARVOL( FL.all.all.E.FOLD ) /= NO_VOLUME loop								--| PARCOURIR TOUS LES VOLUMES MONTES (QUI ONT LEUR PROPRE MORCEAU)
    declare
      FI		: FINFO;
    begin
      GET_F_INFO( "", FL.all.all.E.FOLD, FI );
      if FI.FLAGS( SELECTED ) then
        FORMATTAGE( PARVOL( FL.all.all.E.FOLD ) );								--| S'IL EST SELECTIONNE, DEMANDER SI L'ON VEUT FORMATTER LE VOLUME
      end if;
    end;
    FL:= FL.all.all.NEXT;											--| PASSER AU MORCEAU SUIVANT
   end loop;

end	TRAITE_CMD_INITIALISER;


--______________________________________________________________________________________________________________________

	procedure			SHUT_RESTART_CLEANUP			is

  FL		: FLIST;
begin
  FL:= DESKTOP_LIST;										--| POINTER LES MORCEAUX DE LA LISTE BUREAU
  WHILE FL.all.all.E.FOLD /= NO_FOLDER LOOP								--| POUR TOUS LES VOLUMES MONTES (QUI ONT LEUR PROPRE MORCEAU)
            -- MOVES.EJECTTHROWVOLUME( PARVOL( FL.all.all.E.FOLD ), EJECT =>TRUE, UNMOUNT =>TRUE );			--| RANGER ET DEMONTER LE VOLUME
    FL:= FL.all.all.NEXT;				--| REVENIR AU DEBUT (RETRAIT SUCCESSIF DE LA PREMIÈRE PARTIE)
  END LOOP;

end	SHUT_RESTART_CLEANUP;
--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_REDEMARRER
--PROCEDURE _BOOT; EXTERNAL;				--| VOIR L'UNITE BOOT_ (EXTERNAL POUR EVITER LE REBOUCLAGE)
procedure TRAITE_CMD_REDEMARRER is
begin null;
         -- SHUTRESTARTCLEANUP;				--| RANGER ET DEMONTER LES VOLUMES, ENLEVER LE CURSEUR
  ASM_CODE.SLIT;					--| PLUS D'INTERRUPTION COMME AU DEMARRAGE
      -- _BOOT;					--| REPARTIR AU DEBUT
end;
--|#################################################################################################
--|	PROCEDURE TRAITECMD_ETEINDRE
procedure TRAITE_CMD_ETEINDRE is
         -- D	: DIALOG;
begin
            -- SHUTRESTARTCLEANUP;				--| RANGER ET DEMONTER LES VOLUMES
            -- HIDE_CURSOR;
         -- --  ECRANNOIR; BIP( 200 );				--| ECRAN NOIR ET BIP
            -- SHOW_CURSOR;
            -- DECLARE
               -- D	: DIALOG	:= GETDIALOG( "REBOOT", ECRAN );		--| DIALOGUE STANDARD
               -- REPONSE	: ITEMNUM;
            -- BEGIN
               -- SHOW ( WINDOW(D) );
               -- REPONSE:= MODALDIALOG;				--| DIALOGUE DE REDEMARRAGE
            -- END;
  declare
    V		: FILES.VOLUME	:= FILES.FIRST_VOLUME;
  begin
    while V /= FILES.NO_VOLUME loop									--| ECRIRE LES TAMPONS DE TOUS LES VOLUMES MONTES :
      FILES.FLUSH_VOL( V );										--| LE CATALOGUE EST MODIFIE EN CACHE (SET_F_INFO ...)
      V := FILES.NEXT_VOL( V );
    end loop;
  end;
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;
end;
--|-------------------------------------------------------------------------------------------------
end CLEANUP_CMDS;
