
with ASM_CODE;
separate( FINDER_CODE )
---======================================================================================================================

		package body		CLEANUP_CMDS			is

---======================================================================================================================

  use RESOURCES, MENUS, DIALOGS, FILES;


--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_VIDE_CORBEILLE
procedure TRAITE_CMD_VIDE_CORBEILLE is									--| DETRUIRE LE CONTENU DES CORBEILLES DE TOUS LES VOLUMES
  V		: VOLUME	:= FIRST_VOLUME;								--| MONTES ; UN ELEMENT QUI NE PEUT L'ETRE (FICHIER OUVERT) EST
  RESTE	: BOOLEAN	:= FALSE;										--| LAISSE. PUIS RETIRER DE LA FENETRE CORBEILLE, SI ELLE EST
												--| OUVERTE, LES ELEMENTS DETRUITS
  procedure VIDE ( F :FOLDER ) is									--| DETRUIRE LE CONTENU D'UN DOSSIER EN PROFONDEUR (C'ETAIT
    I		: POSITIVE	:= 1;								--| DELTREE, EN COMMENTAIRE) : TOUJOURS LE I-EME ELEMENT, I NE
  begin												--| CROISSANT QUE POUR SAUTER UN ELEMENT INDESTRUCTIBLE
    loop
      declare
        CI	: CATINFO;
        D	: FOLDER		:= F;
      begin
        begin
          CI := GET_CAT_INFO( ":", F, I );
        exception
          when IO_EXCEPTIONS.END_ERROR => exit;
        end;
        declare
          NOM	: constant STRING	:= ":" & CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
        begin
          if CI.ELTTYPE = FOLDER_ELT then
            VIDE( ACCESS_FOLDER( NOM, F ) );
          end if;
          CAT_DELETE( NOM, D );
        end;
      exception
        when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR =>
          I := I + 1;
          RESTE := TRUE;
      end;
    end loop;
  end VIDE;

begin
  while V /= NO_VOLUME loop
    begin
      VIDE( CORBEILLE_DE( V ) );
      FLUSH_VOL( V );
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;								--| VOLUME SANS CORBEILLE
    end;
    V := NEXT_VOL( V );
  end loop;

  declare
    LC		: constant FLIST	:= LISTE_OUVERTE( (DESKTOP_LIST, FELT_IDX'FIRST) );			--| LA CORBEILLE EST LE PREMIER ELEMENT DU BUREAU
    SAVE_PORT	: GRAF_PORT	:= GET_PORT;
  begin
    if LC /= null then
      for NELT in LC.all.all.T'RANGE loop
        declare
          CI	: CATINFO;
        begin
          CI := GET_CAT_INFO( ":" & LC.all.all.T( NELT ).NAME.S( 1 .. NATURAL( LC.all.all.T( NELT ).NAME.LEN ) ), LC.all.all.E.FOLD );
        exception
          when IO_EXCEPTIONS.NAME_ERROR =>								--| DETRUIT : RETIRE DE LA FENETRE
            LC.all.all.T( NELT ).INFO.FLAGS( SELECTED )  := FALSE;
            LC.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) := TRUE;
        end;
      end loop;
      SET_PORT( LC.all.all.E.DRAW_PORT );
      INVAL_RECT( ZONE_ICONES( LC.all.all.E.DRAW_PORT.all.all.O.PORT_RECT ) );
      SET_PORT( SAVE_PORT );
      CALC_BOX( LC );
      ACTIVATE_SCROLLERS( DESKTOP_LIST.all.all.T( FELT_IDX'FIRST ).INFO.WIN );
    end if;
  end;
  if not RESTE then
    DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( VIDE_CORBEILLE ) );					--| PLUS RIEN A VIDER
  end if;
end TRAITE_CMD_VIDE_CORBEILLE;
--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_EJECTER
procedure TRAITE_CMD_EJECTER is									--| EJECT (MENU RANGEMENT) : LE VOLUME DE LA FENETRE FRONTALE S'IL
  FW		: WINDOW	:= FRONT_WINDOW;								--| Y EN A UNE ACTIVE, SINON LES VOLUMES SELECTIONNES SUR LE
  RESTE		: BOOLEAN	:= FALSE;
begin												--| BUREAU ; ILS RESTENT SUR LE BUREAU, GRISES (VERSION PASCAL,
  if FW /= NO_WINDOW and then HILITED( FW ) and then TYPE_OF( FW ) = FOLDER_WIN					--| QUI ETAIT EN COMMENTAIRE)
     and then LIST_OF( FW ).all.all.E.FOLD /= NO_FOLDER then
    declare
      V	: constant VOLUME	:= PARVOL( LIST_OF( FW ).all.all.E.FOLD );
    begin
      MOVES.EJECT_THROW_VOLUME( V, EJECT => TRUE, UNMOUNT => FALSE );
      RESTE := not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE );							--| LOT 5F : REFUSE (UNE APPLICATION QUI TOURNE)
    end;
  else
    for NELT in DESKTOP_LIST.all.all.T'RANGE loop
      declare
        FI	: FINFO		renames DESKTOP_LIST.all.all.T( NELT ).INFO;
      begin
        if FI.FLAGS( SELECTED ) and then not FI.FLAGS( INVISIBLE ) and then not FI.FLAGS( IS_OFF_LINE )
           and then EST_VOLUME( (DESKTOP_LIST, NELT) ) then							--| LES VOLUMES SEULEMENT (PAS LES ELEMENTS POSES SUR LE BUREAU)
          MOVES.EJECT_THROW_VOLUME( VOLUMES_DU_BUREAU( NELT ), EJECT => TRUE, UNMOUNT => FALSE );
          RESTE := RESTE or not GET_VOL_INFO( VOLUMES_DU_BUREAU( NELT ) ).FLAGS( IS_OFFLINE );			--| LOT 5F : IDEM
        end if;
      end;
    end loop;
  end if;
  if not RESTE then											--| LOT 5F : UN VOLUME REFUSE RESTE A EJECTER
    DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( EJECTER ) );						--| PLUS RIEN A EJECTER DANS LA SELECTION
  end if;
end TRAITE_CMD_EJECTER;


procedure TRAITE_CMD_RANGER is
  F		: constant WINDOW		:= FRONT_WINDOW;						--| RANGER (CLEAN UP) LA FENETRE DOSSIER DE PREMIER PLAN
begin
  if F /= NO_WINDOW and then TYPE_OF( F ) = FOLDER_WIN then
    MOVES.RANGE_FENETRE( F );
  end if;
end TRAITE_CMD_RANGER;


--______________________________________________________________________________________________________________________

	procedure			FORMATTAGE			( VOL :VOLUME )
is												--| INITIALISER UN VOLUME MONTE (INITIALIZE) : CONFIRMATION, PUIS
  P		: constant PERIPHERAL	:= PERIPHERIQUES( VOL );					--| NOM ; LE VOLUME EST ALORS DEMONTE (SES FENETRES FERMEES), LE
  NOM_VOL		: FILNAM;										--| DISQUE INITIALISE PAR DISK_INIT, PUIS REMONTE
  DLG		: DIALOG;
  ITEM_HIT	: ITEM_NUM;
  ICN_DSK		: ICON_HDL		:= GET_ICON( TOOL_UTILS.DISK_ICON_ID );				--| UNE RESSOURCE PARTAGEE : NE PAS LA DETRUIRE
  NOUVEAU		: STR255;
begin
  if not EJECTION_PERMISE( VOL ) then									--| LOT 5F : AVANT TOUTE QUESTION
    return;
  end if;
  if P = NO_PERIPHERAL then
    return;
  end if;
  NAME_OF_VOL( VOL, NOM_VOL );
  PARAM_TEXT( "Toutes les donn" & E_AIGU & "es du volume """ & NOM_VOL.S( 1 .. NATURAL( NOM_VOL.LEN ) )
              & """ seront effac" & E_AIGU & "es. Voulez-vous l'initialiser ?" );
  DLG := GET_NEW_DIALOG( -2 );									--| TEXTE, OK, ANNULER
  SET_DIALOG_ICON( DLG, ICN_DSK );									--| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
  DRAW_DIALOG( DLG );
  ITEM_HIT := MODAL_DIALOG( DLG );
  DISPOSE_DIALOG( DLG );
  if ITEM_HIT /= OK then
    return;
  end if;

  PARAM_TEXT( "Nom du volume initialis" & E_AIGU & " :" );
  DLG := GET_NEW_DIALOG( -3 );									--| ICONE, TEXTE, CHAMP DE SAISIE, OK
  DRAW_DIALOG( DLG );
  ITEM_HIT := MODAL_DIALOG( DLG );
  declare
    TYP		: ITEM_TYPE;
    ACTIF		: BOOLEAN;
    H		: MEMORY.HDL;
    BOITE		: RECT;
  begin
    GET_D_ITEM( DLG, 2, TYP, ACTIF, H, BOITE );								--| LE CHAMP DE SAISIE
    GET_I_TEXT( H, NOUVEAU );
  end;
  DISPOSE_DIALOG( DLG );
  if NOUVEAU.LEN = 0 then										--| UN NOM VIDE : LE NOM PAR DEFAUT
    NOUVEAU.S( 1 .. 10 ) := "Sans titre";
    NOUVEAU.LEN := 10;
  elsif NOUVEAU.LEN > 27 then										--| 27 CARACTERES POUR UN VOLUME (INSIDE MACINTOSH)
    NOUVEAU.LEN := 27;
  end if;

  MOVES.EJECT_THROW_VOLUME( VOL, EJECT => FALSE, UNMOUNT => TRUE );						--| FENETRES FERMEES, Desktop FERME, VOLUME DEMONTE (LE DISQUE
  DISK_INIT.DI_ZERO( P, NOUVEAU.S( 1 .. NATURAL( NOUVEAU.LEN ) ) );						--| RESTE DANS LE LECTEUR), PUIS INITIALISE
  declare
    V		: constant VOLUME		:= MOUNT( P );
  begin
    if V /= NO_VOLUME then
      PERIPHERIQUES( V ) := P;
      POST_MOUNT( V );
    end if;
  end;

end	FORMATTAGE;


--______________________________________________________________________________________________________________________

	procedure			TRAITE_CMD_INITIALISER
is												--| LES VOLUMES SELECTIONNES DU BUREAU, SAUF CELUI DE DEMARRAGE
begin												--| (LE REMONTAGE AJOUTE UN ELEMENT AU BUREAU, HORS DE LA BOUCLE)
  for NELT in DESKTOP_LIST.all.all.T'RANGE loop
    declare
      V		: constant VOLUME		:= VOLUMES_DU_BUREAU( NELT );
    begin
      if V /= NO_VOLUME and then V /= BOOT_VOL and then EST_VOLUME( (DESKTOP_LIST, NELT) )
         and then DESKTOP_LIST.all.all.T( NELT ).INFO.FLAGS( SELECTED )
         and then not DESKTOP_LIST.all.all.T( NELT ).INFO.FLAGS( IS_OFF_LINE ) then
        FORMATTAGE( V );
      end if;
    end;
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
  if ARRET_EN_ATTENTE then										--| LOT 5F : DEJA EN COURS (LE MENU CHOISI DE NOUVEAU)
    return;
  end if;
  for I in GLOBALES.PROGRAMMES'RANGE loop								--| LOT 5B, 5F : DES PROGRAMMES TOURNENT ENCORE : LE
    if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then							--| BUREAU LEUR DEMANDE LEUR FIN UN PAR UN, CHACUN
      ARRET_EN_ATTENTE := TRUE;									--| PASSANT DEVANT (VERIFIE_ARRET), ET ETEINDRA QUAND
    end if;											--| IL N'Y EN AURA PLUS
  end loop;
  if ARRET_EN_ATTENTE then
    ARRET_DE              := NOYAU.NO_TSK;
    GLOBALES.ARRET_REFUSE := FALSE;
    DEBUT_ATTENTE         := CALENDAR.CLOCK;
    return;
  end if;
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
      if FILES.IS_OPEN( DESKTOPS( V ) ) then								--| SON Desktop EST FERME : SA CARTE ET SA LONGUEUR
        ICONS.OUBLIE_VOLUME( V );									--| DANS LE CATALOGUE (QUE SEUL CLOSE ECRIT) NE SE
        RESOURCES.CLOSE_RES_FILE( DESKTOPS( V ) );							--| PERDENT PAS (LOT 4C : LES LIASSES)
      end if;
      FILES.FLUSH_VOL( V );										--| LE CATALOGUE EST MODIFIE EN CACHE (SET_F_INFO ...)
      V := FILES.NEXT_VOL( V );
    end loop;
  end;
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;
end;
--|-------------------------------------------------------------------------------------------------
end CLEANUP_CMDS;
