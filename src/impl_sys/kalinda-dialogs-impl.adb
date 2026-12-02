
with UNCHECKED_CONVERSION;
with KALINDA, ASM_CODE;
use  KALINDA;

separate( KALINDA.DIALOGS )
--======================================================================================================================

		package body			IMPL			is

--======================================================================================================================
--  use SYSTEM, TYPES, MEMORY, DRAW, FONTS, EVENTS, TOOL_UTILS, WINDOWS, CONTROLS, TEXT_EDIT;
  use SYSTEM, TYPES, MEMORY, DRAW, EVENTS, TOOL_UTILS, WINDOWS, CONTROLS, TEXT_EDIT;

				-- INITIALIZATION

  procedure ERROR_SOUND		( SOUND_PROC :ADDRESS );						--| (0)
  procedure SET_DA_FONT		( FONT_NUM :SHORT );						--| (1)

				-- CREATING AND DISPOSING OF DIALOGS

  function  NEW_DIALOG		( TEMPLATE :DLOGS.HDL; BEHIND :WINDOW := NO_WINDOW )	return DIALOG;	--| (2)
  function  GET_NEW_DIALOG		( DIALOG_ID :SHORT; BEHIND :WINDOW := NO_WINDOW )		return DIALOG;	--| (3)
  procedure DISPOSE_DIALOG		( THE_DIALOG :in out DIALOG );					--| (4)
  procedure COULD_DIALOG		( DIALOG_ID :SHORT );						--| (5)
  procedure FREE_DIALOG		( DIALOG_ID :SHORT );						--| (6)

				-- HANDLING DIALOG EVENTS

  function  MODAL_DIALOG		( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC )	return ITEM_NUM;	--| (7)
  function  IS_DIALOG_EVENT		( THE_EVENT :EVENT_RECORD )				return BOOLEAN;	--| (8)
  function  FIND_D_ITEM		( PT :POINT; DANS :DIALOG )				return ITEM_ID;	--| (9)
  procedure DIALOG_SELECT		( THE_EVENT :EVENT_RECORD; THE_DIALOG :DIALOG;				--| (10)
 				  ITEM_HIT :out ITEM_ID; HIT :out BOOLEAN );
  procedure DLG_CUT			( THE_DIALOG :DIALOG );						--| (11)
  procedure DLG_COPY		( THE_DIALOG :DIALOG );						--| (12)
  procedure DLG_PASTE		( THE_DIALOG :DIALOG );						--| (13)
  procedure DLG_DELETE		( THE_DIALOG :DIALOG );						--| (14)
  procedure DRAW_DIALOG		( THE_DIALOG :DIALOG );						--| (15)
  procedure UPDATE_DIALOG		( THE_DIALOG :DIALOG; RGN_UPDATE : RGN_HDL );				--| (16)

				-- INVOKING ALERTS

  function  ALERT			( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC )return ITEM_ID;	--| (17)
  function  STOP_ALERT		( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC )return ITEM_ID;	--| (18)
  function  NOTE_ALERT		( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC )return ITEM_ID;	--| (19)
  function  CAUTION_ALERT		( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC )return ITEM_ID;	--| (20)
  procedure COULD_ALERT		( ALERT_ID :SHORT );						--| (21)
  procedure FREE_ALERT		( ALERT_ID :SHORT );						--| (22)

				-- MANIPULATING ITEMS IN DIALOGS AND ALERTS

  procedure PARAM_TEXT		( PARAM0 :STRING; PARAM1, PARAM2, PARAM3 :STRING := "" );			--| (23)
  procedure GET_D_ITEM		( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;					--| (24)
 				  ITEM_TYP :out ITEM_TYPE; ENABLED :out BOOLEAN;
 				  ITEM :out HDL; BOX :out RECT );
  procedure SET_D_ITEM		( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;					--| (25)
 				  ITEM_TYP :ITEM_TYPE; ENABLED :BOOLEAN; ITEM :HDL; BOX :RECT );
  procedure HIDE_D_ITEM		( THE_DIALOG: DIALOG; THE_ITEM :ITEM_NUM );				--| (26)
  procedure SHOW_D_ITEM		( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM );				--| (27)
  procedure GET_I_TEXT		( ITEM :HDL; TEXT :in out STR255 );					--| (28)
  procedure SET_I_TEXT		( ITEM :HDL; TEXT : STRING );						--| (29)
  procedure SEL_I_TEXT		( THE_DIALOG :DIALOG; ITEM_NO :ITEM_NUM; STRT_SEL, END_SEL :NATURAL );	--| (30)
  function  GET_ALRT_STAGE								return SHORT;	--| (31)
  procedure RESET_ALRT_STAGE;										--| (32)


  DIALOGS_TOC		: constant DISPATCH.TOC ( 0..32 ) := (				--| TABLE DE SAUT
			-- 0  A  7
			ERROR_SOUND'ADDRESS,	SET_DA_FONT'ADDRESS,
			NEW_DIALOG'ADDRESS,		GET_NEW_DIALOG'ADDRESS,
			DISPOSE_DIALOG'ADDRESS,	COULD_DIALOG'ADDRESS,
			FREE_DIALOG'ADDRESS,	MODAL_DIALOG'ADDRESS,
			-- 8  A  15
			IS_DIALOG_EVENT'ADDRESS,	FIND_D_ITEM'ADDRESS,
			DIALOG_SELECT'ADDRESS,	DLG_CUT'ADDRESS,
			DLG_COPY'ADDRESS,		DLG_PASTE'ADDRESS,
			DLG_DELETE'ADDRESS,		DRAW_DIALOG'ADDRESS,
			-- 16  A  23
			UPDATE_DIALOG'ADDRESS,	ALERT'ADDRESS,
			STOP_ALERT'ADDRESS,		NOTE_ALERT'ADDRESS,
			CAUTION_ALERT'ADDRESS,	COULD_ALERT'ADDRESS,
			FREE_ALERT'ADDRESS,		PARAM_TEXT'ADDRESS,
			-- 24  A  31
			GET_D_ITEM'ADDRESS,		SET_D_ITEM'ADDRESS,
			HIDE_D_ITEM'ADDRESS,	SHOW_D_ITEM'ADDRESS,
			GET_I_TEXT'ADDRESS,		SET_I_TEXT'ADDRESS,
			SEL_I_TEXT'ADDRESS,		GET_ALRT_STAGE'ADDRESS,
			-- 32  A  32
			RESET_ALRT_STAGE'ADDRESS
			);



  procedure STD_SOUND_PROC ( NUM_SON :STAGE_NUM );
   
  DLG_FONT		: SHORT			:= FONTS.STANDARD_FONT'POS( FONTS.SYSTEM_FONT );
  ASTAGE			: SHORT			:= -1;
  PREV_ALERT_ID		: SHORT			:= -32768;
  -- RESUMEPROC		: ARESUMEPROC		:= NULL;
  DABEEPER		: ADDRESS			:= STD_SOUND_PROC'ADDRESS;
  DASTRINGS		: array(0..3) of STRING(1..256);
   
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_SOUND_PROC
procedure STD_SOUND_PROC ( NUM_SON :STAGE_NUM ) is
  NBBIPS	: NATURAL	:= NATURAL(NUM_SON);
begin
  if (NBBIPS > 3) then NBBIPS:= 3; end if;
  for NB in 1..NBBIPS loop ASM_CODE.BIP ( FREQ=>700, MSEC=>400); ASM_CODE.WAIT(300); end loop;
end;

--|-------------------------------------------------------------------------------------------------
--|	INITIALISATION ET ALLOCATION
--|-------------------------------------------------------------------------------------------------
   
--|#################################################################################################
--|	PROCEDURE ERROR_SOUND
procedure ERROR_SOUND ( SOUND_PROC: ADDRESS ) is
begin
  DABEEPER := SOUND_PROC;
end;
--|#################################################################################################
--|	PROCEDURE SET_DA_FONT
procedure SET_DA_FONT ( FONT_NUM :SHORT ) is
begin
  DLG_FONT := FONT_NUM;
end;
--|#################################################################################################
   
  -- SUBTYPE ITEM_COUNT 	IS ITEM_ID;
--|-------------------------------------------------------------------------------------------------
--|	CREATION ET DESTRUCTION DE DIALOGUES
--|-------------------------------------------------------------------------------------------------
  use TOOL_UTILS;
  function TO_STRING_HDL	is new UNCHECKED_CONVERSION ( MEMORY.HDL, STRING_HDL );
  function TO_CONTROL	is new UNCHECKED_CONVERSION ( MEMORY.HDL, CONTROLS.CONTROL );
  function TO_PIC_HDL	is new UNCHECKED_CONVERSION ( MEMORY.HDL, DRAW.PIC_HDL );
  function TO_ICON_HDL	is new UNCHECKED_CONVERSION ( MEMORY.HDL, TOOL_UTILS.ICON_HDL );
  function TO_DLOG_HDL	is new UNCHECKED_CONVERSION ( MEMORY.HDL, DLOGS.HDL );
  
--|#################################################################################################
--|	FUNCTION NEW_DIALOG
function NEW_DIALOG (  TEMPLATE :DLOGS.HDL; BEHIND :WINDOW := NO_WINDOW ) return DIALOG is
  TM	: DIALOG_TEMPLATE		renames TEMPLATE.all.all.E;
  ITEM_T	: DLOGS.TABLE_ELEMENTS	renames TEMPLATE.all.all.T;				--| LA POIGNEE CONTENANT LES MODELES
  D	: DIALOG		:= DIALOGS_HDLS.NEW_HANDLE ( ITEM_T'LENGTH );			--| ALLOCATION DU DIALOGUE
  DREC	: DIALOG_RECORD		renames D.all.all.E;
  W	: WINDOW;
begin
  if TM.TITLE_IDX <= 0 then							--| UN DIALOGUE D'ALERTE OU MODAL STANDARD
    W := NEW_WINDOW ( TM.BOUNDS,							--| CREATION D'UNE FENETRE
	"",							--| SANS TITRE
	TM.VISIBLE, ALERT_FRAME, BEHIND, FALSE, TM.REF_CON );
  else
    declare
      STR	:STR255;
    begin
      TOOL_UTILS.GET_IND_STRING ( TM.STRS_ID, TM.TITLE_IDX, STR );
      W := NEW_WINDOW ( TM.BOUNDS,							--| CREATION D'UNE FENETRE
   	  STR.S(1..INTEGER(STR.LEN)),						--| AVEC TITRE
   	  TM.VISIBLE, TM.PROC_ID, BEHIND, TM.GO_AWAY, TM.REF_CON );
    end;
  end if;
 
  DREC := (	WIN		=> W,						--| LA FENETRE ASSOCIEE
		TEXT_H		=> null,
		EDIT_FIELD	=> 0,
		EDIT_OPEN		=> FALSE,
		A_DEF_ITEM	=> 1
		);
  WINDOWS.SET_W_KIND( W, DIALOG_KIND );						--| INDIQUE UNE FENETRE DIALOGUE
 
PREPARE_ITEM_LIST:
  declare
    use CONTROLS;
    ITEM		: DIALOGS_HDLS.TABLE_ELEMENTS	renames D.all.all.T;				--| LA POIGNEE A REMPLIR AVEC LES HDL
    function TO_HDL	is new UNCHECKED_CONVERSION ( CONTROL, MEMORY.HDL );
  begin
    for NI in 1..ITEM_NUM( ITEM_T'LENGTH ) loop						--| PARCOURS POUR FAIRE DESSINER LES CONTROLES ET VALIDER LEURS RECTANGLES
      declare
--        pragma SUPPRESS (ALL_CHECKS);
        SRC	: ITEM_TEMPLATE	renames ITEM_T(NI);
        DST	: ITEM_RECORD	renames ITEM(NI);
      begin
        DST.ENABLED := SRC.ENABLED;							--| RECOPIER LA BANNIERE
        case SRC.KIND is
        when BUTTON..USER_CONTROL =>							--| ITEMS CONTROLES
          if SRC.KIND = USER_CONTROL then
            DST := (KIND	=> USER_CONTROL,
  	ENABLED	=> SRC.ENABLED,
  	BOUNDS	=> SRC.BOUNDS,
  	H	=> TO_HDL( CONTROLS.GET_NEW_CONTROL ( SRC.ID, DREC.WIN ) )
	);
          else
            declare
              use CONTROLS;
              STR	:STR255;
            begin
              TOOL_UTILS.GET_IND_STRING(  TM.STRS_ID, SRC.ID, STR );
              if SRC.KIND = BUTTON then
		DST := (  KIND	=> BUTTON,
			ENABLED	=> SRC.ENABLED,
			BOUNDS	=> SRC.BOUNDS,
			H	=> TO_HDL(
					CONTROLS.NEW_CONTROL( DREC.WIN, SRC.BOUNDS,
						STR.S( 1 .. INTEGER( STR.LEN ) ),
						PROC_ID => PUSH_BUTTON
					)
				   )
			);
              elsif SRC.KIND = CHECK then
		DST := (  KIND	=> CHECK,
			ENABLED	=> SRC.ENABLED,
			BOUNDS	=> SRC.BOUNDS,
			H	=> TO_HDL(
					CONTROLS.NEW_CONTROL( DREC.WIN, SRC.BOUNDS,
						STR.S( 1 .. INTEGER( STR.LEN ) ),
						PROC_ID => CHECK_BOX
					)
				   )
			);
              else
		DST := (  KIND	=> RADIO,
			ENABLED	=> SRC.ENABLED,
			BOUNDS	=> SRC.BOUNDS,
			H	=> TO_HDL(
					CONTROLS.NEW_CONTROL( DREC.WIN, SRC.BOUNDS,
						STR.S( 1 .. INTEGER( STR.LEN ) ),
						PROC_ID => RADIO_BUTTON
					)
				   )
			);
              end if;
            end;
          end if;
          VALID_RECT ( SRC.BOUNDS );				--| LE RECTANGLE DU CONTROLE N'EST PAS A METTRE A JOUR
  
        when STATIC_TEXT | EDIT_TEXT =>
 --| - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
 --|	ITEMS TEXTES
          declare
            E	: DIALOG_RECORD	renames D.all.all.E;
          begin
            if E.EDIT_FIELD = 0 then				--| PAS DE CHAMP EDITABLE ASSOCIE A UN EDITEUR
              if E.TEXT_H = null then				--| S'IL N'Y A PAS D'EDITEUR, EN ALLOUER UN
                E.TEXT_H := TE_NEW ( SRC.BOUNDS, SRC.BOUNDS );
              end if;
              if SRC.KIND = EDIT_TEXT then			--| SI L'ON A UN CHAMP EDITABLE
                E.TEXT_H.all.all.E.DEST_RECT := SRC.BOUNDS;
                E.TEXT_H.all.all.E.VIEW_RECT := SRC.BOUNDS;			--| INDIQUER LES RECTANGLES CARACTERISTIQUES
                E.EDIT_FIELD := NI;				--| INDIQUER L'INDICE DU CHAMP DE TEXTE EDITABLE EN COURS (ON NE REPASSERA PLUS ICI DORENAVANT)
              end if;
            end if;
          end;

          declare
            STR	:STR255;
            SH	: STRING_HDL;				--| AMENER LA CHAINE DU TEXTE STATIQUE OU DU DEFAUT D'EDIT
          begin
            TOOL_UTILS.GET_IND_STRING ( TM.STRS_ID, SRC.ID, STR );
            SH := TOOL_UTILS.NEW_STRING ( STR.S(1..INTEGER(STR.LEN)) );		--| AMENER LA CHAINE DU TEXTE STATIQUE OU DU DEFAUT D'EDIT

            if SRC.KIND = STATIC_TEXT then 			--| SI L'ON A DU TEXTE STATIQUE
              DST := (KIND	=> STATIC_TEXT,
	ENABLED	=> SRC.ENABLED,
	BOUNDS	=> SRC.BOUNDS,
	H	=> STRS.TO_HDL( SH )
	);
              declare
                L	: NATURAL	:= CHAR'POS ( DASTRINGS(0)(1) );
                INUTILE	: NATURAL;
                S	: STRING_HDL	:= TO_STRING_HDL ( DST.H );
              begin
                INUTILE := TOOL_UTILS.MUNGER ( S, 1, "^0", 1, 2, DASTRINGS(0)(2..L+1), 2, L );
                L := CHAR'POS ( DASTRINGS(1)(1) );
                INUTILE := TOOL_UTILS.MUNGER ( S, 1, "^1", 1, 2, DASTRINGS(1)(2..L+1), 2, L );
                L := CHAR'POS ( DASTRINGS(2)(1) );
                INUTILE := TOOL_UTILS.MUNGER ( S, 1, "^2", 1, 2, DASTRINGS(2)(2..L+1), 2, L );
                L := CHAR'POS ( DASTRINGS(3)(1) );
                INUTILE := TOOL_UTILS.MUNGER ( S, 1, "^3", 1, 2, DASTRINGS(3)(2..L+1), 2, L );
              end;
  
            else					--| SI L'ON A UN TEXTE EDITABLE
              DST := (KIND	=> EDIT_TEXT,
	ENABLED	=> SRC.ENABLED,
	BOUNDS	=> SRC.BOUNDS,
	H	=> STRS.TO_HDL( SH )
	);
              declare
                E	: DIALOG_RECORD	renames D.all.all.E;
              begin
                if D.all.all.E.EDIT_FIELD = NI then			--| SI LE TEXTE EST CELUI EN EDITION
                  TE_SET_TEXT ( SH, E.TEXT_H );			--| METTRE LE TEXTE PAR DEFAUT
                  TE_SET_SELECT ( 0, E.TEXT_H.all.all.E.H_TEXT.all.all.E, E.TEXT_H );	--| LE SELECTIONNER (TEXTE INITIAL A EDITER)
                end if;
              end;
            end if;
          end;
          INVAL_RECT ( DST.BOUNDS );
  --|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  --|	ITEMS ICONE ET IMAGE
        when ICON_ITEM	=>
          DST := (	KIND	=> ICON_ITEM,
	ENABLED	=> SRC.ENABLED,
	BOUNDS	=> SRC.BOUNDS,
	H	=> RESOURCES.GET_RESOURCE ( ('I','C','O','N'), SRC.ID )
	);
          INVAL_RECT ( DST.BOUNDS );
        when PICT_ITEM	=>
          DST := (	KIND	=> PICT_ITEM,
	ENABLED	=> SRC.ENABLED,
	BOUNDS	=> SRC.BOUNDS,
	H	=> RESOURCES.GET_RESOURCE ( ('P','I','C','T'), SRC.ID )
	);
          INVAL_RECT ( DST.BOUNDS );
  --|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  --|	ITEMS UTILISATEURS
        when USER_ITEM =>
          DST := (	KIND	=> USER_ITEM,
	ENABLED	=> SRC.ENABLED,
	BOUNDS	=> SRC.BOUNDS,
	H	=> RESOURCES.GET_RESOURCE ( ('C','D','E','F'), SRC.ID )
	);
	INVAL_RECT ( DST.BOUNDS );
        end case;
      end;
    end loop;
  end PREPARE_ITEM_LIST;
 
  TEXT_FONT ( DLG_FONT );				--| METTRE LA POLICE DU PORT FENETRE A CELLE DES DIALOGUES
  if TM.VISIBLE then				--| TRACER LES CONTROLES SI LA FENETRE EST VISIBLE
    CONTROLS.DRAW_CONTROLS ( DREC.WIN );
  end if;
  return D;
end NEW_DIALOG;
--|#################################################################################################
--|	FUNCTION GET_NEW_DIALOG
function GET_NEW_DIALOG ( DIALOG_ID :SHORT; BEHIND :WINDOW := NO_WINDOW ) return DIALOG is  
  TEMPLATE	: DLOGS.HDL
 	:= TO_DLOG_HDL ( RESOURCES.GET_RESOURCE ( ('D','L','O','G'), DIALOG_ID ) );
begin
  return NEW_DIALOG ( TEMPLATE, BEHIND );
end;
--|#################################################################################################
--|	PROCEDURE DISPOSE_DIALOG
procedure DISPOSE_DIALOG ( THE_DIALOG :in out DIALOG ) is
  use TEXT_EDIT.TE_RECS;
  DREC	: DIALOG_RECORD	renames THE_DIALOG.all.all.E;
begin
  DISPOSE_WINDOW( DREC.WIN );										--| FERME LA FENETRE ET DETRUIT TOUS LES CONTROLES ATTACHES
  declare
    TEH	: TE_HDL	:= DREC.TEXT_H;									--| S'OCCUPER D'UN EDITEUR DE TEXTE EVENTUEL
  begin
    if TE_RECS."/="( TEH, null ) then
      TE_DISPOSE( DREC.TEXT_H );
    end if;
  end;
 
  declare												--| TRAITER LES EVENTUELLES CHAINES STATIQUES OU D'INITIALISATION D'EDITEUR
    ITEM_T	: DIALOGS_HDLS.TABLE_ELEMENTS	renames THE_DIALOG.all.all.T;					--| LA POIGNEE A REMPLIR AVEC LES HDL
  begin
    for NI in 1..ITEM_NUM( ITEM_T'LENGTH ) loop								--| PARCOURS POUR FAIRE DESSINER LES CONTROLES ET VALIDER LEURS RECTANGLES
      declare
        ITEM	: ITEM_RECORD	renames ITEM_T(NI);
        use STRS;
    begin
        if (ITEM.KIND = STATIC_TEXT or ITEM.KIND = EDIT_TEXT) and then ITEM.H /= null then
          DISPOS_HANDLE ( ITEM.H );
        end if;
    end;
    end loop;
  end;
  DIALOGS_HDLS.DISPOS_HANDLE ( THE_DIALOG );
end DISPOSE_DIALOG;
--|#################################################################################################
--|	PROCEDURE COULD_DIALOG
procedure COULD_DIALOG ( DIALOG_ID :SHORT ) is
  TEMPLATE	: MEMORY.HDL := RESOURCES.GET_RESOURCE ( ('D','L','O','G'), DIALOG_ID );
begin
  MEMORY.HNO_PURGE ( TEMPLATE );
end;
--|#################################################################################################
 --|	PROCEDURE FREE_DIALOG
procedure FREE_DIALOG ( DIALOG_ID :SHORT ) is
  TEMPLATE	: MEMORY.HDL := RESOURCES.GET_RESOURCE ( ('D','L','O','G'), DIALOG_ID );
begin
  MEMORY.HPURGE ( TEMPLATE );
end;
--|#################################################################################################

--|-------------------------------------------------------------------------------------------------
--|	TRAITEMENT DES EVENT_RECORDS DIALOGUES
--|-------------------------------------------------------------------------------------------------
   
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE FLASH_OK_BUTTON
procedure FLASH_OK_BUTTON ( D :DIALOG ) is
  BOX	: RECT;
  TYP	: ITEM_TYPE;
  ENAB	: BOOLEAN;
  H	: MEMORY.HDL;
begin
  GET_D_ITEM ( D, OK, TYP, ENAB, H, BOX );			--| ALLER CHERCHER L'ITEM 1
  if TYP = BUTTON then
    declare
      use CONTROLS;
      function TO_CONTROL is new UNCHECKED_CONVERSION ( MEMORY.HDL, CONTROL );
      C	:CONTROL	:= TO_CONTROL ( H );
    begin
      HILITE_CONTROL ( C, CONTROLS.BUTTON_OR_BOX );		--| ALLUMER LE BOUTON
      while EVENTS.WAIT_MOUSE_UP loop
null; --        DELAY ( 0.1 );				--| ATTENDRE UN DIXIEME DE SECONDE ENVIRON
      end loop;
      HILITE_CONTROL ( C, CONTROLS.NOTHING );			--| ETEINDRE LE BOUTON
    end;
  end if;
end FLASH_OK_BUTTON;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_FILTER
procedure STD_FILTER ( D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is
begin
  ITEM_HIT := 0;					--| ITEM 1 SUPPOSE
  GOT := FALSE;
  if EVT.WHAT = KEY_DOWN and then CHAR'VAL ( EVT.VALUE mod 256 ) = ASCII.CR then	--| LE CARACTERE EST UN RETOUR
    FLASH_OK_BUTTON ( D );
    ITEM_HIT := OK;					--| ITEM 1 SUPPOSE
    GOT := TRUE;
  end if;
end STD_FILTER;
--|#################################################################################################
--|	FUNCTION MODAL_DIALOG
function MODAL_DIALOG ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_NUM is
  EVT		: EVENT_RECORD;
  function TO_DIALOG is new UNCHECKED_CONVERSION ( WINDOW, DIALOG );
  I_HIT		: ITEM_ID;
  FILTER		: ADDRESS		:= FILTER_PROC;							--| ADRESSE DE LA PROCEDURE DE FILTRAGE
begin
  loop
    GET_NEXT_EVENT ( EVERY_EVENT - KEY_UP - DISK_EVENT, EVT );						--| PRENDRE UN EVENEMENT
    if EVT.WHAT /= NULL_EVENT then
      declare
        procedure MY_FILTER ( THE_DIALOG :DIALOG; THE_EVENT :out EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );
        pragma INTERFACE ( ADA, MY_FILTER );
        for MY_FILTER use at FILTER;
        GOT, HIT	: BOOLEAN;
      begin
        MY_FILTER ( D, EVT, I_HIT, GOT );								--| APPELER LE FILTRE
        if not GOT then										--| SI L'EVENEMENT N'A PAS ETE TRAITE
          DIALOG_SELECT ( EVT, D, I_HIT, HIT );								--| CONTINUER LE TRAITEMENT STANDARD
        end if;
        exit when HIT;										--| SORTIE SEULEMENT QUAND ON A QUELQUE CHOSE DECLARE TOUCHE
      end;
    end if;
  end loop;
  return I_HIT;
end MODAL_DIALOG;
--|#################################################################################################
--|	FUNCTION IS_DIALOG_EVENT
function IS_DIALOG_EVENT ( THE_EVENT :EVENT_RECORD ) return BOOLEAN is
  INUTILE	: WIN_ZONE;
  W	: WINDOW;
  function TO_WINDOW	is new UNCHECKED_CONVERSION ( MEMORY.HDL, WINDOW );
begin
  case THE_EVENT.WHAT is
  when MOUSE_DOWN => 
    FIND_WINDOW( THE_EVENT.WHERE, W, INUTILE );
  when UPDATE_EVENT | ACTIVATE_EVENT =>
    W := TO_WINDOW( THE_EVENT.MESSAGE );
  when others =>
    W := FRONT_WINDOW;
  end case;
 
  if W /= NO_WINDOW then
    return HILITED( W ) and (WINDOWS.GET_W_KIND( W ) = DIALOG_KIND);
  else 
    return FALSE;
  end if;
end IS_DIALOG_EVENT;
--|#################################################################################################
--|	FUNCTION  FIND_D_ITEM
function FIND_D_ITEM ( PT :POINT; DANS :DIALOG ) return ITEM_ID is
  NODERNIERELEMENT	: ITEM_ID	:= ITEM_ID( DANS.all.all.T'LENGTH);
begin
  for I in 1..NODERNIERELEMENT loop
    declare
      IR	: ITEM_RECORD	renames DANS.all.all.T(I);
    begin
      if PT_IN_RECT ( PT, IR.BOUNDS ) then 
        return I; end if;
    end;
  end loop;
  return NO_ITEM_ID;
end FIND_D_ITEM;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_BEEP
procedure CALL_BEEP ( NUM_SON :STAGE_NUM ) is
  procedure BEEP ( NUM_SON :STAGE_NUM ); pragma INTERFACE ( ADA, BEEP ); for BEEP use at DABEEPER;
begin
  BEEP ( NUM_SON );
end;


				-------------
procedure				DIALOG_SELECT		( THE_EVENT  :EVENT_RECORD;
							  THE_DIALOG :DIALOG;
							  ITEM_HIT   :out ITEM_ID;
							  HIT	   :out BOOLEAN
							)
is
  D	: DIALOG_RECORD		renames THE_DIALOG.all.all.E;
  T	: DIALOGS_HDLS.TABLE_ELEMENTS	renames THE_DIALOG.all.all.T;
begin
  HIT      := FALSE;
  ITEM_HIT := 0;

  case THE_EVENT.WHAT is
  when MOUSE_DOWN =>
    if not DRAW.PT_IN_RGN( THE_EVENT.WHERE, WINDOWS.GET_W_STRUC_RGN( D.WIN ) ) then
      CALL_BEEP ( 1 );
    else
      declare
        LOCPT	: POINT		:= THE_EVENT.WHERE;
        IT	: ITEM_ID;
      begin
        LOCPT := GLOBAL_TO_LOCAL ( LOCPT );
        IT    := FIND_D_ITEM( LOCPT, THE_DIALOG );

        if IT /= 0 then
          declare
            ITYP	: ITEM_TYPE;
            ENAB	: BOOLEAN;
            H	: HDL;
            BOX	: RECT;
          begin
            GET_D_ITEM( THE_DIALOG, IT, ITYP, ENAB, H, BOX );
            CLIP_RECT ( BOX );

            if D.EDIT_FIELD /= 0 and IT /= D.EDIT_FIELD then				--| IL Y AVAIT UN CHAMP ACTIF QUI N'EST PAS L'ITEM CONCERNE
              TE_DEACTIVATE ( D.TEXT_H );						--| DESACTIVER CE CHAMP DE TEXTE
              T( D.EDIT_FIELD ).H := STRS.TO_HDL( TEXT_EDIT.TE_GET_TEXT( D.TEXT_H ) );		--| TEXTE DE L'EDITEUR MIS DANS L'ITEM
              D.EDIT_OPEN := FALSE;
            end if;

            if T( IT ).KIND = EDIT_TEXT then						--| ON A POINTE UN EDITEUR
              if IT /= D.EDIT_FIELD then						--| SI CE N'EST PAS CELUI EN FONCTION
                D.TEXT_H.all.all.E.DEST_RECT := BOX;					--| METTRE LES RECTANGLES CARACTERISTIQUES
                D.TEXT_H.all.all.E.VIEW_RECT := BOX;
                TE_SET_TEXT( TO_STRING_HDL( T( IT ).H ), D.TEXT_H );				--| METTRE LE TEXTE IDOINE (IL EST ENSUITE RECALCULE)
                TE_UPDATE  ( BOX, D.TEXT_H );						--| FAIRE LA MISE A JOUR DE L'AFFICHAGE DU TEXTE
                TE_ACTIVATE( D.TEXT_H );						--| ACTIVER LE TEXTE (TRAIT D'INSERTION)
                D.EDIT_FIELD := IT;							--| MENTIONNER L'ID DE TEXTE ACTIF
                D.EDIT_OPEN := TRUE;							--| IL Y A UN EDITEUR OUVERT
              end if;
              TE_CLICK( LOCPT, THE_EVENT.MODIF( MAJUSCULE ), D.TEXT_H );			--| GERER LE CLIQUE
              ITEM_HIT := IT;								--| RENDRE L'ID DE L'ELEMENT TOUCHE
  
            elsif T( IT ).KIND in BUTTON..USER_CONTROL then
              declare
                use CONTROLS;
                CP	: CONTROL_PART := TRACK_CONTROL( TO_CONTROL( T( IT ).H ), LOCPT );
              begin 
                if CP = NOTHING then							--| SI HORS DES ZONES DE CONTROLE
                  ITEM_HIT := 0;							--| PAS D'ID D'ITEM 
                else
                  ITEM_HIT := IT;							--| RENDRE L'ID D'ITEM
                end if;
              end;
            else null;
            end if;
          end;
	if T( IT ).ENABLED then							--| SI L'ELEMENT RAPPORTE CE QUI LUI ARRIVE
	  HIT := TRUE;								--| RENDRE L'INDICATEUR DE VALIDITE DU ITEM_HIT
	end if;
        end if;
      end;
    end if;
 
  when KEY_DOWN =>
    if D.EDIT_OPEN then								--| S'IL Y A UN EDITEUR ACTIF
      declare
        ITYP	: ITEM_TYPE;
        ENAB	: BOOLEAN;
        H		: HDL;
        BOX	: RECT;
      begin
        GET_D_ITEM( THE_DIALOG, D.EDIT_FIELD, ITYP, ENAB, H, BOX );				--| PRENDRE LES CARACTERISTIQUES DE L'ITEM
        TEXT_EDIT.TE_KEY( CHAR'VAL( THE_EVENT.VALUE mod 256 ), D.TEXT_H );			--| TRAITER LA PRESSION DE TOUCHE
        ITEM_HIT := D.EDIT_FIELD;							--| RENDRE L'ID D'ITEM
      end;
    end if;
   
  when UPDATE_EVENT =>
    WINDOWS.BEGIN_UPDATE( D.WIN );
    DRAW_DIALOG( THE_DIALOG );
    WINDOWS.END_UPDATE( D.WIN );
   
  when ACTIVATE_EVENT => null;
    if THE_EVENT.MODIF( ACTIVATION ) then
      if D.EDIT_FIELD /= 0 then
        TE_ACTIVATE( D.TEXT_H );
        D.EDIT_OPEN := TRUE;
      end if;
    else
      if D.EDIT_OPEN then
        TE_DEACTIVATE( D.TEXT_H );
        D.EDIT_OPEN := FALSE;
      end if;
    end if;
  when EN_ARRIERE_PLAN => HILITE_WINDOW( FRONT_WINDOW, FALSE );
  when EN_AVANT_PLAN   => HILITE_WINDOW( FRONT_WINDOW, TRUE );
  when others => null;
  end case;

end	DIALOG_SELECT;
	-------------


--|#################################################################################################
--|	PROCEDURE DLG_CUT
procedure DLG_CUT ( THE_DIALOG :DIALOG ) is
  use TEXT_EDIT.TE_RECS;
  D	: DIALOG_RECORD	renames THE_DIALOG.all.all.E;
begin
  if TE_RECS."/="( D.TEXT_H, null ) and then (D.EDIT_FIELD /= 0) then
    TE_CUT ( D.TEXT_H );
  end if;
end DLG_CUT;
--|#################################################################################################
--|	PROCEDURE DLG_COPY
procedure DLG_COPY ( THE_DIALOG :DIALOG ) is
  use TEXT_EDIT.TE_RECS;
  D	: DIALOG_RECORD	renames THE_DIALOG.all.all.E;
begin
  if TE_RECS."/="( D.TEXT_H, null ) and then (D.EDIT_FIELD /= 0) then
    TE_COPY ( D.TEXT_H );
  end if;
end DLG_COPY;
--|#################################################################################################
--|	PROCEDURE DLG_PASTE
procedure DLG_PASTE ( THE_DIALOG :DIALOG ) is
  use TEXT_EDIT.TE_RECS;
 D	: DIALOG_RECORD	renames THE_DIALOG.all.all.E;
begin
  if TE_RECS."/="( D.TEXT_H, null ) and then (D.EDIT_FIELD /= 0) then
    TE_PASTE ( D.TEXT_H );
  end if;
end;
--|#################################################################################################
--|	PROCEDURE DLG_DELETE
procedure DLG_DELETE ( THE_DIALOG :DIALOG ) is
  use TEXT_EDIT.TE_RECS;
  D	: DIALOG_RECORD	renames THE_DIALOG.all.all.E;
begin
  if TE_RECS."/="( D.TEXT_H, null ) and then (D.EDIT_FIELD /= 0) then
    TE_DELETE ( D.TEXT_H );
  end if;
end;
--|#################################################################################################
--|	PROCEDURE DRAW_DIALOG
procedure DRAW_DIALOG ( THE_DIALOG :DIALOG ) is
  use TEXT_EDIT.TE_RECS;
  use TOOL_UTILS.STRS;
  T	: DIALOGS_HDLS.TABLE_ELEMENTS	renames  THE_DIALOG.all.all.T;
  D		: DIALOG_RECORD	renames THE_DIALOG.all.all.E;
  TER		: TE_REC	renames D.TEXT_H.all.all.E;
  SAVETEXT		: STRING_HDL	:= null;
  SAVEVIEW		: RECT;
  SAVEDEST		: RECT;
  SAVE_SEL_START		: NATURAL;
  SAVE_SEL_END		: NATURAL;
  SAVE_CLIP		: RGN_HDL;
  CLIP		: RGN_HDL;
begin
  if not WINDOWS.VISIBLE( D.WIN ) then 
    return;
  end if;
  GET_CLIP ( SAVE_CLIP );									--| GARER LE CLIP DE DEPART
  CONTROLS.DRAW_CONTROLS ( D.WIN );								--| COMMENCER PAR TOUS LES CONTROLES
  
  for NI in T'range loop
    declare 
      BOX	: RECT	:= T(NI).BOUNDS;
    begin
      RECT_RGN ( CLIP, BOX );									--| FABRIQUER UN CLIP AUTOUR DE LA ZONE D'ELEMENT
      SECT_RGN ( SAVE_CLIP, CLIP, CLIP );							--| REDUIRE AU CLIP DE DEPART
      SET_CLIP ( CLIP );									--| METTRE LE CLIP A CETTE INTERSECTION
      DISPOSE_RGN ( CLIP );									--| PLUS BESOIN DE CETTE REGION DE CALCUL

      case T(NI).KIND is
      when STATIC_TEXT..EDIT_TEXT =>								--| ITEM TEXTE
        if D.EDIT_OPEN then									--| S'IL Y A UN ACTIF
          TE_DEACTIVATE ( D.TEXT_H );								--| LE DESACTIVER (PLUS DE CARET NI D'HILITE)
        end if;
  
        if D.EDIT_FIELD /= NI then								--| SI L'ITEM TRACE N'EST PAS CELUI ASSOCIE A L'EDITEUR
          if TOOL_UTILS.STRS."="( SAVETEXT, null ) then						--| S'IL N'Y A PAS EU DE SAUVEGARDE DES PARAMETRES DU TEXTE ASSOCIE
            SAVETEXT := TE_GET_TEXT ( D.TEXT_H );							--| GARER LE TEXTE DU TE_REC (IL SERT POUR TOUS LES CHAMPS ET ON VA L'UTILISER POUR UN AUTRE CHAMP)
            SAVEVIEW := TER.VIEW_RECT;								--| GARER LES RECTANGLES CARACTERISTIQUES
            SAVEDEST := TER.DEST_RECT;
            SAVE_SEL_START := TER.SEL_START;
            SAVE_SEL_END := TER.SEL_END;
          end if;
          TE_SET_TEXT ( TO_STRING_HDL ( T(NI).H ), D.TEXT_H );					--| REMPLACER LE TEXTE DANS LE TE_REC
          TER.VIEW_RECT := BOX;								--| REPLACER LES RECTANGLES CARACTERITIQUES
          TER.DEST_RECT := BOX;
        else										--| L'ITEM TRACE EST CELUI EN ACTIVITE
          if  STRS."/="( SAVETEXT, null )  then
            TE_SET_TEXT ( SAVETEXT, D.TEXT_H );							--| REMETTRE LE TEXTE DU CHAMP ACTIF
            TER.VIEW_RECT := SAVEVIEW;								--| REMETTRE LES RECTANGLES CARACTERITIQUES DU CHAMP ACTIF
            TER.DEST_RECT := SAVEDEST;
            TER.SEL_START := SAVE_SEL_START;
            TER.SEL_END := SAVE_SEL_END;
          end if;
        end if;
 
        if T(NI).KIND = EDIT_TEXT then				--| UN TEXTE EDITABLE EST ENCADRE
          declare
            RCADRE	: RECT	:= TER.VIEW_RECT;			--| PRENDRE LE RECTANGLE D'AFFICHAGE
          begin
            INSET_RECT( RCADRE, (-3, -3) );				--| L'ETENDRE DE 3 A L'EXTERIEUR
            CLIP_RECT ( RCADRE );				--| AGRANDIR LE CLIP (SINON LE CADRE NE SE TRACE PAS ! )
            FRAME_RECT ( RCADRE );				--| ENCADRER
          end;
        end if;
        TE_CAL_TEXT ( D.TEXT_H );				--| RECALCULER LA DISPOSITION DU TEXTE
        TE_UPDATE  ( TER.VIEW_RECT, D.TEXT_H );			--| L'AFFICHER
   
      when ICON_ITEM =>
        TOOL_UTILS.PLOT_ICON ( BOX, TO_ICON_HDL ( T(NI).H ) );
  
      when PICT_ITEM => null;
      when USER_ITEM =>
        if T(NI).H /= null then
          declare
            procedure MY_ITEM ( THE_WINDOW :WINDOW; ITEM_NO :ITEM_NUM );
            pragma INTERFACE ( ADA, MY_ITEM ); for MY_ITEM use at T(NI).H.all;
          begin
            MY_ITEM ( D.WIN, NI );
          end;
        end if;
      when others => null;
      end case;
    end;
  end loop;
  
  if  STRS."/="( SAVETEXT, null ) then				--| ON A DÛ GARER LE TEXTE D'UN CHAMP ACTIF
    TE_SET_TEXT ( SAVETEXT, D.TEXT_H );				--| LE REMETTRE DANS LE TE_REC
    TER.VIEW_RECT := SAVEVIEW;				--| AINSI QUE LES RECTANGLES CARACTERISTIQUES
    TER.DEST_RECT := SAVEDEST;
    TER.SEL_START := SAVE_SEL_START;
    TER.SEL_END := SAVE_SEL_END;
  end if;
  if D.EDIT_OPEN then				--| SI LE CHAMP ETAIT OUVERT
    TE_ACTIVATE ( D.TEXT_H );				--| L'ACTIVER
  end if;
 
  SET_CLIP ( SAVE_CLIP );				--| REMETTRE LE CLIP D'ORIGINE
end DRAW_DIALOG;
--|#################################################################################################
--|	PROCEDURE UPDATE_DIALOG
procedure UPDATE_DIALOG ( THE_DIALOG :DIALOG; RGN_UPDATE : RGN_HDL ) is
  SAVE_CLIP	: RGN_HDL;
begin
  GET_CLIP ( SAVE_CLIP );				--| GARER LE CLIP ACTUEL
  SET_CLIP ( RGN_UPDATE );				--| METTRE LE CLIP A LA REGION DE MISE A JOUR
  DRAW_DIALOG ( THE_DIALOG );				--| FAIRE DESSINER LE DIALOGUE
  SET_CLIP ( SAVE_CLIP );				--| REMETTRE LE CLIP D'ORIGINE
end;
--|#################################################################################################

--|-------------------------------------------------------------------------------------------------
--|	APPEL DES ALERTES
--|-------------------------------------------------------------------------------------------------
   
--|-------------------------------------------------------------------------------------------------
--|	FUNCTION ALERT_ICON
function ALERT_ICON ( ID :SHORT; FILTER :ADDRESS; THE_ICON :TOOL_UTILS.ICON_HDL := null ) return ITEM_ID is
  use TOOL_UTILS.ICNS;
  HAT	: DLOGS.HDL	:= TO_DLOG_HDL ( RESOURCES.GET_RESOURCE ( ('D','L','O','G'), ID ) );
  A_T	: DIALOG_TEMPLATE		renames HAT.all.all.E;
begin
  if ID /= PREV_ALERT_ID then
    PREV_ALERT_ID := ID;
    ASTAGE := 0;
  else
    ASTAGE := ASTAGE + 1;
    if ASTAGE > 3 then
      ASTAGE := 3;
    end if;
  end if;
 
  CALL_BEEP ( A_T.STAGES(STAGE_NUM( ASTAGE )).SOUND );
  if A_T.STAGES(STAGE_NUM( ASTAGE )).BOX_DRWN then
    declare
      D	: DIALOG	:= NEW_DIALOG ( HAT );
      INUM	: ITEM_NUM;
      use TOOL_UTILS;
  begin
      if ICNS."/="( THE_ICON, null ) then
        TOOL_UTILS.PLOT_ICON ( ((V=> 10, H=> 20) , (V=> 42, H=> 52)), THE_ICON );
      end if;
      INUM := MODAL_DIALOG ( D, FILTER );
      DISPOSE_DIALOG ( D );
      return INUM;
  end;
 end if;
 return 0;
end ALERT_ICON;
--|-------------------------------------------------------------------------------------------------
   
--|#################################################################################################
--|	FUNCTION ALERT
function ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is
begin 
  return ALERT_ICON ( ALERT_ID, FILTER_PROC, null );
end;
--|#################################################################################################
--|	FUNCTION STOP_ALERT
function STOP_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is
  use TOOL_UTILS;
begin 
  return ALERT_ICON ( ALERT_ID, FILTER_PROC, TOOL_UTILS.GET_ICON ( ALERT_ICON_ID ) );
end;
--|#################################################################################################
--|	FUNCTION NOTE_ALERT
function NOTE_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is
  use TOOL_UTILS;
begin 
  return ALERT_ICON ( ALERT_ID, FILTER_PROC, TOOL_UTILS.GET_ICON ( NOTE_ICON_ID ) );
end;
--|#################################################################################################
--|	FUNCTION CAUTION_ALERT
function CAUTION_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is
  use TOOL_UTILS;
begin 
  return ALERT_ICON ( ALERT_ID, FILTER_PROC, TOOL_UTILS.GET_ICON ( CAUTION_ICON_ID ) );
end;
--|#################################################################################################
--|	PROCEDURE COULD_ALERT
procedure COULD_ALERT ( ALERT_ID :SHORT ) is
begin null;
end;
--|#################################################################################################
--|	PROCEDURE FREE_ALERT
procedure FREE_ALERT ( ALERT_ID :SHORT ) is
begin null;
end;
--|-------------------------------------------------------------------------------------------------
--|	MANIPULATION DES ELEMENTS DES DIALOGUES ET DES ALERTES
--|-------------------------------------------------------------------------------------------------
   
--|#################################################################################################
--|	PROCEDURE PARAM_TEXT
procedure PARAM_TEXT ( PARAM0 :STRING; PARAM1, PARAM2, PARAM3 :STRING := "" ) is
  L	: NATURAL;
begin
  L := PARAM0'LENGTH; 
  if L > 255 then L := 255; end if;
  DASTRINGS(0)(1) := CHAR'VAL(L);
  DASTRINGS(0)(2..L+1) := PARAM0;
  L := PARAM1'LENGTH; 
  if L > 255 then L := 255; end if;
  DASTRINGS(1)(1) := CHAR'VAL(L);
  DASTRINGS(1)(2..L+1) := PARAM1;
  L := PARAM2'LENGTH; 
  if L > 255 then L := 255; end if;
  DASTRINGS(2)(1) := CHAR'VAL(L);
  DASTRINGS(2)(2..L+1) := PARAM2;
  L := PARAM3'LENGTH; 
  if L > 255 then L := 255; end if;
  DASTRINGS(3)(1) := CHAR'VAL(L);
  DASTRINGS(3)(2..L+1) := PARAM3;
end PARAM_TEXT;
--|#################################################################################################
--|	PROCEDURE GET_D_ITEM
procedure GET_D_ITEM ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID; ITEM_TYP :out ITEM_TYPE; ENABLED :out BOOLEAN; ITEM :out HDL; BOX :out RECT ) is
  II	: ITEM_RECORD	renames THE_DIALOG.all.all.T(ITEM_NO);
  use DRAW.PICTURES, STRS, TOOL_UTILS.ICNS;
begin
  ITEM_TYP := II.KIND;
  ENABLED := II.ENABLED;
  BOX := II.BOUNDS;
  ITEM := II.H;
end GET_D_ITEM;
--|#################################################################################################
--|	PROCEDURE SET_D_ITEM
procedure SET_D_ITEM ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID; ITEM_TYP :ITEM_TYPE; ENABLED :BOOLEAN; ITEM :HDL; BOX :RECT ) is
  II	: ITEM_RECORD	renames THE_DIALOG.all.all.T(ITEM_NO);
begin
  II := ( KIND => ITEM_TYP, ENABLED=> ENABLED, BOUNDS=> BOX, H=> ITEM );
end;
--|#################################################################################################
--|	PROCEDURE HIDE_D_ITEM
procedure HIDE_D_ITEM ( THE_DIALOG: DIALOG; THE_ITEM :ITEM_NUM ) is
  E	: DIALOG_RECORD		renames  THE_DIALOG.all.all.E;
  T	: DIALOGS_HDLS.TABLE_ELEMENTS	renames  THE_DIALOG.all.all.T;
  R	: RECT		:= T(THE_ITEM).BOUNDS;
begin
  if R.TOP_LEFT.H < 8192 then				--| L'ITEM N'EST PAS CACHE
    if T(THE_ITEM).KIND = EDIT_TEXT then
      INSET_RECT ( R, (-3,-3) );
      if E.EDIT_FIELD = THE_ITEM then
        T(THE_ITEM).H := STRS.TO_HDL ( TEXT_EDIT.TE_GET_TEXT ( E.TEXT_H ) );
        TE_DEACTIVATE ( E.TEXT_H );
        E.EDIT_OPEN := FALSE;
      end if;
    elsif  T(THE_ITEM).KIND = BUTTON then
      INSET_RECT ( R, (-4,-4) );
    end if;
    INVAL_RECT ( R );
    OFFSET_RECT ( T(THE_ITEM).BOUNDS, (H=> 16384, V=> 0) );
  end if;
end HIDE_D_ITEM;
--|#################################################################################################
--|	PROCEDURE SHOW_D_ITEM
procedure SHOW_D_ITEM ( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM ) is
  E	: DIALOG_RECORD		renames  THE_DIALOG.all.all.E;
  T	: DIALOGS_HDLS.TABLE_ELEMENTS	renames  THE_DIALOG.all.all.T;
  R	: RECT		:= T(THE_ITEM).BOUNDS;
begin
  if R.TOP_LEFT.H > 8192 then				--| L'ITEM N'EST PAS CACHE
    OFFSET_RECT ( R, (H=> -16384, V=> 0) );
    if T(THE_ITEM).KIND = EDIT_TEXT then
      INSET_RECT ( R, (-3,-3) );
      if E.EDIT_OPEN then
        if E.EDIT_FIELD /= THE_ITEM then
          T(E.EDIT_FIELD).H := STRS.TO_HDL ( TEXT_EDIT.TE_GET_TEXT ( E.TEXT_H ) );
          TE_DEACTIVATE ( E.TEXT_H );
        end if;
      else
        E.EDIT_OPEN := TRUE;
      end if;
      TEXT_EDIT.TE_SET_TEXT ( TO_STRING_HDL ( T(THE_ITEM).H ), E.TEXT_H );
      TE_ACTIVATE ( E.TEXT_H );
      E.EDIT_OPEN := TRUE;
    elsif  T(THE_ITEM).KIND = BUTTON then
      INSET_RECT ( R, (-4,-4) );
    end if;
    VALID_RECT ( R );
    OFFSET_RECT ( T(THE_ITEM).BOUNDS, (H=> -16384, V=> 0) );
  end if;
end;
--|#################################################################################################
--|	FUNCTION GET_I_TEXT
procedure GET_I_TEXT ( ITEM :HDL; TEXT :in out STR255 ) is
  SH	:STRING_HDL	:= TO_STRING_HDL ( ITEM );
  L	:INTEGER	:= SH.all.all.E;
begin
  TEXT.LEN := UBYTE(L); TEXT.S( 1 .. L ) := STRING( SH.all.all.T(1 .. L ) );
end;
--|#################################################################################################
--|	PROCEDURE SET_I_TEXT
procedure SET_I_TEXT ( ITEM :HDL; TEXT : STRING ) is
  HS	: STRING_HDL	:= TO_STRING_HDL ( ITEM );
begin
  TOOL_UTILS.SET_STRING ( HS, TEXT );
end;
--|#################################################################################################
--|	PROCEDURE SEL_I_TEXT
procedure SEL_I_TEXT ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_NUM; STRT_SEL, END_SEL :NATURAL ) is
  E	: DIALOG_RECORD		renames  THE_DIALOG.all.all.E;
  T	: DIALOGS_HDLS.TABLE_ELEMENTS	renames  THE_DIALOG.all.all.T;
begin
  if E.EDIT_OPEN then
    if E.EDIT_FIELD /= ITEM_NO then
      TE_DEACTIVATE ( E.TEXT_H );
      T(E.EDIT_FIELD).H := STRS.TO_HDL ( TEXT_EDIT.TE_GET_TEXT ( E.TEXT_H ) );		--| TEXTE DE L'EDITEUR MIS DANS L'ITEM
    else
      goto SELECTION;
    end if;
  else					--| L'EDITEUR N'EST PAS OUVERT
    E.EDIT_OPEN := TRUE;
  end if;
  TEXT_EDIT.TE_SET_TEXT ( TO_STRING_HDL ( T(ITEM_NO).H ), E.TEXT_H );
  TE_ACTIVATE ( E.TEXT_H );
  E.EDIT_FIELD := ITEM_NO;
<<SELECTION>>
  TE_SET_SELECT ( STRT_SEL, END_SEL, E.TEXT_H );
end SEL_I_TEXT;
--|#################################################################################################
--|	FUNCTION GET_ALRT_STAGE
function GET_ALRT_STAGE return SHORT is
begin 
  return ASTAGE;
end;
--|#################################################################################################
--|	PROCEDURE RESET_ALRT_STAGE
procedure RESET_ALRT_STAGE is
begin
  ASTAGE := -1;
end;

-- --|	ATTENTION !! SPECIFIQUE GNAT POUR POUVOIR UTILISER LES EXCEPTIONS
-- 
--   procedure RAISE_EXCEPTION	( AEXC_DATA :ADDRESS; MESSAGE :STRING :="" ); pragma EXPORT (C, RAISE_EXCEPTION, "__gnat_raise_exception");	--| POUR QUE LE COMPILATEUR PUISSE FAIRE LES "RAISE"
--   procedure SUIVRE_EXCEPTION	( AEXC_DATA :ADDRESS );	      pragma EXPORT (C, SUIVRE_EXCEPTION, "__gnat_raise_nodefer_with_msg");	--| POUR QUE LE COMPILATEUR PUISSE FAIRE REMONTER UN RAISE NON TRAITE
-- 
-- 
--   EXCEPTION_COURANTE	: ADDRESS;		      pragma EXPORT (ADA, EXCEPTION_COURANTE, "DIALOGS_EXCEPTION_COURANTE" );
--   ADRESSE_BLOC_SAUT		: ADDRESS	:= NULL_ADDRESS;	      pragma EXPORT (ADA, ADRESSE_BLOC_SAUT, "DIALOGS_ADRESSE_BLOC_SAUT" );
  		

			
-- --|#################################################################################################
-- --|  	PROCEDURE RAISE_EXCEPTION
-- procedure RAISE_EXCEPTION ( AEXC_DATA :ADDRESS; MESSAGE :STRING :="" ) is
--   type EXCEPTION_DATA is record							--| VERSION MINIMALE DE LA STRUCTURE GNAT JUSTE POUR AVOIR LA CHAINE EXCEPTION
-- 	  NOT_HANDLED_BY_OTHERS	: BOOLEAN;					--| RIEN A FAIRE
-- 	  LANG		: CHARACTER;					--| PAREIL
-- 	  NAME_LENGTH		: NATURAL;					--| LONGUEUR DE LA CHAINE
-- 	  FULL_NAME		: ADDRESS;					--| ADRESSE DES CARACTERES AVEC NULL CAR EN FIN (CHAINE C)
-- 	end record;
-- begin								--| A FAIRE : FENETRE BOMBE AVEC LA CHAINE "SOURCE LOCATION" EN CONVENTION C (NULL EN FIN) ET LE NUM DE LIGNE
-- 
--   if ADRESSE_BLOC_SAUT /= NULL_ADDRESS then						--| IL Y A UN TRAITEUR D'EXCEPTION
--     EXCEPTION_COURANTE := AEXC_DATA;							--| INDIQUER L EXCEPTION COURANTE
--     ASM(								--| REMONTER LES CADRES ET SAUTER AU TRAITEUR D EXCEPTION
-- 		"MOV  8(%%EAX) ,  %%ECX"	& ASCII.LF &				--| ADRESSE ESP DANS LE CODE APPELANT AU NIVEAU DU TRAITEUR
-- 	"REMONTE:"			& ASCII.LF &
-- 		"MOV    %%EBP  ,  %%EAX"	& ASCII.LF &				--| CONSERVER LE EBP ACTUEL
-- 		"MOV   (%%EBP) ,  %%EBP"	& ASCII.LF &				--| REMONTER EBP A L ADRESSE DU CADRE SUPERIEUR
-- 		"CMP    %%ECX  ,  %%EBP"	& ASCII.LF &				--| COMPARER L ADRESSE CADRE SUPERIEURE A L ESP LIMITE
-- 		"JL   REMONTE"		& ASCII.LF &				--| SI INFERIEURE REMONTER ENCORE
-- 								--| LE EBP EST DEVENU SUPERIEUR OU EGAL A L ESP LIMITE EAX POINTE A CADRE INFERIEUR
-- 		"LEAL  8(%%EAX),  %%ESP"	& ASCII.LF &				--| REPOSITIONNER ESP DEUX MOTS AU DESSUS DE EAX (MANGE LE EBP ET L ADRESSE RETOUR DU CALL)
-- 		"MOV   4(%%EAX),  %%EAX"	& ASCII.LF &				--| AMENER L ADRESSE ENTREE TRAITEUR DANS EAX
-- 		"JMP    *%%EAX"		,				--| SAUTER
-- 
-- 	INPUTS =>	ADDRESS'ASM_INPUT ("a", ADRESSE_BLOC_SAUT),				--| INTERFACAGE DE L'ASM, ADRESSE DE BLOC DANS EAX
-- 	VOLATILE => TRUE							--| NO OPTIMISATION
--     );
--   else								--| PAS DE TRAITEUR D'EXCEPTION, "BOMBE"
--     declare
--       EXC_DAT	: EXCEPTION_DATA;		for EXC_DAT'ADDRESS use AEXC_DATA;				--| POINTER LE BLOC IDENTIFICATION
--       EXC_STR	: STRING (1 .. EXC_DAT.NAME_LENGTH-1);	for EXC_STR'ADDRESS use EXC_DAT.FULL_NAME;			--| CARACTERES SITUANT L EXCEPTION (SAUF NULL DE FIN)
--     begin
--       PARAM_TEXT ( EXC_STR );							--| METTRE LE NOM COMPLET D'EXCEPTION EN PARAMETRE DE L'ALERTE
--       declare
--         DLG	: DIALOG	:= GET_NEW_DIALOG ( -1 );					--| DIALOGUE
--       begin
--         DRAW_DIALOG ( DLG );							--| DESSINER LE DIALOGUE
--         ASM_CODE.SLIT; ASM_CODE.PROC_WAIT;						--| COUPER LES INTERRUPTIONS ET STOPPER LE PROCESSEUR
--         loop null; end loop;							--| NORMALEMENT INUTILE ON EST EN HLT
--       end;
--     end;
--   end if;
-- end RAISE_EXCEPTION;
-- --|#################################################################################################
-- --|  	PROCEDURE SUIVRE_EXCEPTION						--| SI UN TRAITEUR N A PAS D ALTERNATIVE TRAITANTE IL RENVOIE AU TRAITEUR DU DESSUS
-- procedure SUIVRE_EXCEPTION ( AEXC_DATA :ADDRESS ) is
-- begin
--   RAISE_EXCEPTION ( AEXC_DATA );							--| ON  RELANCE AVEC ADRESSE_BLOC_SAUT MIS A JOUR PAR LE CODE PRODUIT PAR LE COMPILATEUR
-- end SUIVRE_EXCEPTION;
-- --|#################################################################################################
-- 
-- procedure ACCESS_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER);		pragma EXPORT (ADA, ACCESS_EXCEPTION, "__gnat_rcheck_CE_Access_Check");
-- procedure ACCESS_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER) is
-- begin
--   stop_excep;
-- end ACCESS_EXCEPTION;
-- 
-- procedure OVERFLOW_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER);		pragma EXPORT (ADA, OVERFLOW_EXCEPTION, "__gnat_rcheck_CE_Overflow_Check");
-- procedure OVERFLOW_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER) is
-- begin
--   stop_excep;
-- end OVERFLOW_EXCEPTION;
-- 
-- procedure RANGE_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER);		pragma EXPORT (ADA, RANGE_EXCEPTION, "__gnat_rcheck_CE_Range_Check");
-- procedure RANGE_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER) is
-- begin
--   stop_excep;
-- end RANGE_EXCEPTION;
-- 
-- procedure INDEX_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER);		pragma EXPORT (ADA, INDEX_EXCEPTION, "__gnat_rcheck_CE_Index_Check");
-- procedure INDEX_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER) is
-- begin
--   stop_excep;
-- end INDEX_EXCEPTION;
-- 
-- procedure LENGTH_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER);		pragma EXPORT (ADA, LENGTH_EXCEPTION, "__gnat_rcheck_CE_Length_Check");
-- procedure LENGTH_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER) is
-- begin
--   stop_excep;
-- end LENGTH_EXCEPTION;
-- 
-- procedure DISCRIMINANT_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER);		pragma EXPORT (ADA, DISCRIMINANT_EXCEPTION, "__gnat_rcheck_CE_Discriminant_Check");
-- procedure DISCRIMINANT_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER) is
-- begin
--   stop_excep;
-- end DISCRIMINANT_EXCEPTION;
-- 
-- procedure INVAL_DATA_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER);		pragma EXPORT (ADA, INVAL_DATA_EXCEPTION, "__gnat_rcheck_CE_Invalid_Data");
-- procedure INVAL_DATA_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER) is
-- begin
--   stop_excep;
-- end INVAL_DATA_EXCEPTION;
-- 
-- procedure DIV_ZERO_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER);		pragma EXPORT (ADA, DIV_ZERO_EXCEPTION, "__gnat_rcheck_CE_Divide_By_Zero");
-- procedure DIV_ZERO_EXCEPTION ( FILE :ADDRESS; LINE :INTEGER) is
-- begin
--   stop_excep;
-- end DIV_ZERO_EXCEPTION;


begin
  for N in 0..3 loop
    DASTRINGS(1)(1):= ASCII.NUL;
  end loop;
  STD_FILTER_PROC := STD_FILTER'ADDRESS;

  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_DIALOGS ) := DIALOGS_TOC'ADDRESS;					--| PORTER L'ADRESSE DE TOC DIALOGS DANS LA TABLE DES TOCS DU SYSTEME
  end if;
--======================================================================================================================
end	IMPL;
