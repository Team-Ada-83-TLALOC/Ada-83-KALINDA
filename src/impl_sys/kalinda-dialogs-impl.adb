
with UNCHECKED_CONVERSION;
with KALINDA, ASM_CODE;
with GLOBALES;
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
      delay 0.13;											--| 8 TOPS COMME LE MACINTOSH (LA BOUCLE SUR WAIT_MOUSE_UP NE
												--| SE TERMINAIT PAS POUR UN RETOUR AU CLAVIER : L'ALERTE
												--| RESTAIT BLOQUEE, LE BOUTON OK ALLUME)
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
  G		: constant GLOBALES.APROG_TASK_GLOBS	:= GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) );		--| LOT 5F : LE PROGRAMME EST DANS UN DIALOGUE (EN_DIALOGUE) :
												--| LA DEMANDE DE FIN DU BUREAU ATTEND QU'IL EN SORTE, ET
												--| LE TEMPS PASSE A REPONDRE NE COMPTE PAS DANS L'ATTENTE
  AUTRES	: array ( 1 .. 8 ) of WINDOW;									--| LOT 5F : LES AUTRES FENETRES DU PROGRAMME A METTRE A
  NB_AUTRES	: NATURAL		:= 0;								--| JOUR PENDANT LE DIALOGUE, QUE LE FILTRE N'A PAS TRACEES :
  function TO_WINDOW	is new UNCHECKED_CONVERSION ( MEMORY.HDL, WINDOW );				--| LEUR MISE A JOUR EST ACQUITTEE (SANS QUOI L'EVENEMENT
												--| REVENAIT SANS FIN), PUIS DEMANDEE DE NOUVEAU A LA FIN,
												--| COMME LE FAIT STANDARD FILE (AUTRE_FENETRE)
  procedure NOTE_AUTRE ( W :WINDOW ) is
    VIDE	: BOOLEAN;
  begin
    if W = NO_WINDOW then										--| LE FOND DU BUREAU (MISE A JOUR SANS FENETRE) : RIEN
      return;											--| A DIFFERER
    end if;
    BEGIN_UPDATE( W );
    VIDE := EMPTY_RGN( PORT_OF( W ).all.all.O.VIS_RGN );							--| LOT 5G : RIEN DE VISIBLE A TRACER : LE FILTRE DU
    END_UPDATE( W );										--| PROGRAMME L'A FAIT (BONJOUR), OU TOUT EST SOUS LE
    if VIDE then											--| DIALOGUE (SA DISPARITION LE DECOUVRIRA) : PAS DE
      return;											--| SECOND TRACE A LA FIN
    end if;
    for I in 1 .. NB_AUTRES loop
      if AUTRES( I ) = W then
        return;
      end if;
    end loop;
    if NB_AUTRES < AUTRES'LAST then
      NB_AUTRES := NB_AUTRES + 1;
      AUTRES( NB_AUTRES ) := W;
    end if;
  end NOTE_AUTRE;

  procedure RETRACE_AUTRES is
    SAUVE	: constant GRAF_PORT	:= GET_PORT;
  begin
    for I in 1 .. NB_AUTRES loop
      SET_PORT( PORT_OF( AUTRES( I ) ) );
      INVAL_RECT( GET_PORT.all.all.O.PORT_RECT );
    end loop;
    SET_PORT( SAUVE );
  end RETRACE_AUTRES;

begin
  if FILTER = NULL_ADDRESS then									--| LOT 5F : SANS FILTRE, LE FILTRE STANDARD (INSIDE
    FILTER := STD_FILTER_PROC;									--| MACINTOSH : filterProc NIL). DANS UNE APPLICATION, LA
  end if;												--| VALEUR PAR DEFAUT EST SA PROPRE COPIE DE STD_FILTER_PROC,
												--| JAMAIS INITIALISEE : NULLE, ELLE FAISAIT SAUTER A 0
  G.all.EN_DIALOGUE := G.all.EN_DIALOGUE + 1;
  loop
    GET_NEXT_EVENT ( EVERY_EVENT - KEY_UP - DISK_EVENT, EVT );						--| PRENDRE UN EVENEMENT
    if EVT.WHAT = NULL_EVENT and then D.all.all.E.EDIT_OPEN then					--| RIEN : LE TRAIT D'INSERTION DU CHAMP DE SAISIE CLIGNOTE
      TE_IDLE( D.all.all.E.TEXT_H );
    end if;
    declare
      procedure MY_FILTER ( THE_DIALOG :DIALOG; THE_EVENT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );
      pragma INTERFACE ( ADA, MY_FILTER );
      for MY_FILTER use at FILTER;
      GOT	: BOOLEAN;
      HIT	: BOOLEAN			:= FALSE;							--| ETAIT LU SANS VALEUR QUAND LE FILTRE TRAITAIT L'EVENEMENT
    begin
      MY_FILTER ( D, EVT, I_HIT, GOT );								--| LOT 5E : LE FILTRE RECOIT AUSSI LES EVENEMENTS NULS
      if GOT then										--| (INSIDE MACINTOSH, ModalDialog : STANDARD FILE Y SUIT
        HIT := TRUE;									--| LES VOLUMES) ; LE FILTRE A TRAITE L'EVENEMENT : C'EST
      elsif EVT.WHAT = UPDATE_EVENT and then TO_WINDOW( EVT.MESSAGE ) /= D.all.all.E.WIN then			--| LOT 5F : UNE AUTRE FENETRE
        NOTE_AUTRE( TO_WINDOW( EVT.MESSAGE ) );
      elsif EVT.WHAT /= NULL_EVENT then							--| LA REPONSE ; SINON LE TRAITEMENT STANDARD
        DIALOG_SELECT ( EVT, D, I_HIT, HIT );
      end if;
      exit when HIT;									--| SORTIE SEULEMENT QUAND ON A QUELQUE CHOSE DECLARE TOUCHE
    end;
  end loop;
  G.all.EN_DIALOGUE := G.all.EN_DIALOGUE - 1;
  RETRACE_AUTRES;
  return I_HIT;
exception
  when others =>										--| FIN IMPOSEE (EXIT_TO_SHELL), EXCEPTION DU FILTRE
    G.all.EN_DIALOGUE := G.all.EN_DIALOGUE - 1;
    RETRACE_AUTRES;
    raise;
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
  function TO_WINDOW	is new UNCHECKED_CONVERSION ( MEMORY.HDL, WINDOW );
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
        RIEN	: BOOLEAN		:= FALSE;								--| LOT 6O : LE CONTROLE N'A RENDU AUCUNE PARTIE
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
                  RIEN := TRUE;
                else
                  ITEM_HIT := IT;							--| RENDRE L'ID D'ITEM
                end if;
              end;
            else null;
            end if;
          end;
          if T( IT ).ENABLED and not RIEN then								--| SI L'ELEMENT RAPPORTE CE QUI LUI ARRIVE
            HIT := TRUE;										--| (LOT 6O : PAS QUAND SON CONTROLE N'A RIEN
          end if;											--| RENDU : BOUTON INACTIF, RELACHE DEHORS)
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
    if TO_WINDOW( THE_EVENT.MESSAGE ) = D.WIN then							--| LOT 5F : SEULEMENT LA MISE A JOUR DU DIALOGUE : CELLE
      WINDOWS.BEGIN_UPDATE( D.WIN );									--| D'UNE AUTRE FENETRE TRACAIT LE DIALOGUE ET RESTAIT
      DRAW_DIALOG( THE_DIALOG );									--| DUE, ET L'EVENEMENT REVENAIT SANS FIN
      WINDOWS.END_UPDATE( D.WIN );
    end if;
   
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
										--| LOT 5D : PLUS DE renames DE D.TEXT_H.all.all.E,
										--| NUL DANS UN DIALOGUE SANS TEXTE (STANDARD FILE)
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
  if D.EDIT_OPEN then										--| LOT 6G : LE CHAMP ACTIF EST DESACTIVE UNE FOIS, AVANT LA BOUCLE,
    TE_DEACTIVATE ( D.TEXT_H );									--| SOUS LA DECOUPE DE DEPART (C'ETAIT DANS LA BOUCLE, SOUS CELLE
  end if;												--| DU PREMIER ELEMENT)
  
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
  
        if D.EDIT_FIELD /= NI then								--| SI L'ITEM TRACE N'EST PAS CELUI ASSOCIE A L'EDITEUR
          if TOOL_UTILS.STRS."="( SAVETEXT, null ) then						--| S'IL N'Y A PAS EU DE SAUVEGARDE DES PARAMETRES DU TEXTE ASSOCIE
            SAVETEXT := TE_GET_TEXT ( D.TEXT_H );							--| GARER LE TEXTE DU TE_REC (IL SERT POUR TOUS LES CHAMPS ET ON VA L'UTILISER POUR UN AUTRE CHAMP)
            SAVEVIEW := D.TEXT_H.all.all.E.VIEW_RECT;								--| GARER LES RECTANGLES CARACTERISTIQUES
            SAVEDEST := D.TEXT_H.all.all.E.DEST_RECT;
            SAVE_SEL_START := D.TEXT_H.all.all.E.SEL_START;
            SAVE_SEL_END := D.TEXT_H.all.all.E.SEL_END;
          end if;
          TE_SET_TEXT ( TO_STRING_HDL ( T(NI).H ), D.TEXT_H );					--| REMPLACER LE TEXTE DANS LE TE_REC
          D.TEXT_H.all.all.E.VIEW_RECT := BOX;								--| REPLACER LES RECTANGLES CARACTERITIQUES
          D.TEXT_H.all.all.E.DEST_RECT := BOX;
        else										--| L'ITEM TRACE EST CELUI EN ACTIVITE
          if  STRS."/="( SAVETEXT, null )  then
            TE_SET_TEXT ( SAVETEXT, D.TEXT_H );							--| REMETTRE LE TEXTE DU CHAMP ACTIF
            D.TEXT_H.all.all.E.VIEW_RECT := SAVEVIEW;								--| REMETTRE LES RECTANGLES CARACTERITIQUES DU CHAMP ACTIF
            D.TEXT_H.all.all.E.DEST_RECT := SAVEDEST;
            D.TEXT_H.all.all.E.SEL_START := SAVE_SEL_START;
            D.TEXT_H.all.all.E.SEL_END := SAVE_SEL_END;
          end if;
        end if;
 
        if T(NI).KIND = EDIT_TEXT then				--| UN TEXTE EDITABLE EST ENCADRE
          declare
            RCADRE	: RECT	:= D.TEXT_H.all.all.E.VIEW_RECT;			--| PRENDRE LE RECTANGLE D'AFFICHAGE
          begin
            INSET_RECT( RCADRE, (-3, -3) );				--| L'ETENDRE DE 3 A L'EXTERIEUR
            CLIP_RECT ( RCADRE );				--| AGRANDIR LE CLIP (SINON LE CADRE NE SE TRACE PAS ! )
            FRAME_RECT ( RCADRE );				--| ENCADRER
          end;
        end if;
        TE_CAL_TEXT ( D.TEXT_H );				--| RECALCULER LA DISPOSITION DU TEXTE
        TE_UPDATE  ( D.TEXT_H.all.all.E.VIEW_RECT, D.TEXT_H );			--| L'AFFICHER
   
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
    D.TEXT_H.all.all.E.VIEW_RECT := SAVEVIEW;				--| AINSI QUE LES RECTANGLES CARACTERISTIQUES
    D.TEXT_H.all.all.E.DEST_RECT := SAVEDEST;
    D.TEXT_H.all.all.E.SEL_START := SAVE_SEL_START;
    D.TEXT_H.all.all.E.SEL_END := SAVE_SEL_END;
  end if;
  SET_CLIP ( SAVE_CLIP );										--| REMETTRE LE CLIP D'ORIGINE (LOT 6G : AVANT L'ACTIVATION, QUI
  DISPOSE_RGN ( SAVE_CLIP );										--| INVERSAIT LA SELECTION SOUS LA DECOUPE DU DERNIER ELEMENT : LE
  if D.EDIT_OPEN then										--| NOM PROPOSE D'UN DIALOGUE N'APPARAISSAIT PAS CHOISI ; LA COPIE
    TE_ACTIVATE ( D.TEXT_H );										--| DE LA DECOUPE ETAIT PERDUE)
  end if;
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

--|	LE DETOURNEMENT DES __gnat_rcheck_* ET DE __gnat_raise_exception (PROPRE A GNAT, EN
--|	ASSEMBLEUR, DESACTIVE) EST RETIRE : LE FINDER TRAITE LUI-MEME LES EXCEPTIONS DE SA BOUCLE
--|	D'EVENEMENTS PAR UNE ALERTE (LOT 3D, FINDER_CODE.REPRISE), EN ADA 83.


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
