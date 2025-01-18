--	Vincent MORIN		Universite de Bretagne Occidentale		2018-2025	Licence CC BY-SA 4.0
--	1	2	3	4	5	6	7	8	9	10	11	12

with text_io; use text_io;

with UNCHECKED_CONVERSION, SYSTEM;
with KALINDA, GLOBALES;

separate( KALINDA.MENUS )
--======================================================================================================================

		package body			IMPL

--======================================================================================================================
is

  use SYSTEM, TYPES, NOYAU, DRAW;

			--  I N I T I A L I Z A T I O N    A N D    A L L O C A T I O N

  function  NEW_MENU		( NUMBER :MENU_ID; ENTITLED :STRING )			return MENU;	--| (0)
  function  GET_MENU		( RESOURCE_ID :SHORT )				return MENU;	--| (1)
  procedure DISPOSE_MENU		( THE_MENU :in out MENU );						--| (2)

			--  F O R M I N G    T H E    M E N U S

  procedure APPEND_MENU		( TO_MENU :in out MENU; DATA :STRING );					--| (3)
  procedure ADD_RES_NAMES		( THE_MENU :in out MENU; THE_TYPE :RES_TYPE; AFTER_ITEM :LINE_ID );		--| (4)

			--  F O R M I N G    T H E    M E N U    B A R

  procedure INSERT_MENU		( THE_MENU :MENU; BEFORE :MENU_ID );					--| (5)
  procedure DRAW_MENU_BAR;										--| (6)
  procedure DELETE_MENU		( OF_ID :MENU_ID );							--| (7)
  procedure CLEAR_MENU_BAR;										--| (8)
  function  GET_NEW_M_BAR		( MENU_BAR_ID :SHORT )				return MBAR;	--| (9)
  function  GET_MENU_BAR								return MBAR;	--| (10)
  procedure SET_MENU_BAR		( MB :MBAR );							--| (11)

			--  C H O O S I N G    F R O M    A    M E N U

  function  MENU_SELECT		( START_PT :POINT )					return COORD;	--| (12)
  function  MENU_KEY		( CH :CHAR )					return COORD;	--| (13)
  procedure HILITE_MENU		( OF_ID :MENU_ID );							--| (14)

			--  C O N T R O L L I N G    T H E    A P P E A R A N C E    O F    I T E M S

  procedure SET_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :STRING );			--| (15)
  procedure GET_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :in out STR255 );		--| (16)
  procedure DISABLE_ITEM		( IN_MENU :MENU; ITEM :LINE_ID );					--| (17)
  procedure ENABLE_ITEM		( IN_MENU :MENU; ITEM :LINE_ID );					--| (18)
  procedure CHECK_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; CHECKED :BOOLEAN );			--| (19)
  procedure SET_ITEM_MARK		( IN_MENU :MENU; ITEM :LINE_ID; MARK_CHAR :CHAR );			--| (20)
  function  GET_ITEM_MARK		( IN_MENU :MENU; ITEM :LINE_ID )			return CHAR;	--| (21)
  procedure SET_ITEM_ICON		( IN_MENU :MENU; ITEM :LINE_ID; ICON :UBYTE );				--| (22)
  function  GET_ITEM_ICON		( IN_MENU :MENU; ITEM :LINE_ID )			return UBYTE;	--| (23)
  procedure SET_ITEM_STYLE		( IN_MENU :MENU; ITEM :LINE_ID; CH_STYLE :STYLE );			--| (24)
  function  GET_ITEM_STYLE		( IN_MENU :MENU; ITEM :LINE_ID )			return STYLE;	--| (25)

			--  M I S C E L L A N E O U S    R O U T I N E S

  procedure CALC_MENU_SIZE		( THE_MENU :MENU );							--| (26)
  function  COUNT_M_ITEM		( THE_MENU :MENU )					return SHORT;	--| (27)
  function  GET_M_HDL		( M :MENU_ID )					return MENU;	--| (28)
  procedure FLASH_MENU_BAR		( M :MENU_ID );							--| (29)
  procedure SET_MENU_FLASH		( COUNT :SHORT );							--| (30)


  MENUS_TOC		:constant DISPATCH.TOC ( 0..30 ) := (						--| TABLE DE SAUT
			--  0  A  7
			NEW_MENU'ADDRESS,		GET_MENU'ADDRESS,
			DISPOSE_MENU'ADDRESS,	APPEND_MENU'ADDRESS,
			ADD_RES_NAMES'ADDRESS,	INSERT_MENU'ADDRESS,
			DRAW_MENU_BAR'ADDRESS,	DELETE_MENU'ADDRESS,
			--  8  A  15
			CLEAR_MENU_BAR'ADDRESS,	GET_NEW_M_BAR'ADDRESS,
			GET_MENU_BAR'ADDRESS,	SET_MENU_BAR'ADDRESS,
			MENU_SELECT'ADDRESS,	MENU_KEY'ADDRESS,
			HILITE_MENU'ADDRESS,	SET_ITEM'ADDRESS,
			-- 16  A  23
			GET_ITEM'ADDRESS,		DISABLE_ITEM'ADDRESS,
			ENABLE_ITEM'ADDRESS,	CHECK_ITEM'ADDRESS,
			SET_ITEM_MARK'ADDRESS,	GET_ITEM_MARK'ADDRESS,
			SET_ITEM_ICON'ADDRESS,	GET_ITEM_ICON'ADDRESS,
			-- 24  A  30
			SET_ITEM_STYLE'ADDRESS,	GET_ITEM_STYLE'ADDRESS,
			CALC_MENU_SIZE'ADDRESS,	COUNT_M_ITEM'ADDRESS,
			GET_M_HDL'ADDRESS,		FLASH_MENU_BAR'ADDRESS,
			SET_MENU_FLASH'ADDRESS
			);


  CMD			: constant CHAR	:= CHARACTER'VAL( 17 );
  COCHE			: constant CHAR	:= CHARACTER'VAL( 18 );
  DIAMANT			: constant CHAR	:= CHARACTER'VAL( 19 );
  POMME			: constant CHAR	:= CHARACTER'VAL( 20 );
   
  MENU_BAR_HEIGHT		: SHORT	renames WINDOWS.MBAR_HEIGHT;
   
			--  R O U T I N E S    I N T E R N E S

  procedure AJOUTE_AU_MENU_PROGS		( TID :NOYAU.TSK );
  procedure COMMUTE_PAR_NUMERO_AU_MENU_PROG	( ANCIENNE :NOYAU.TSK; NUMERO_NEW_TASK :LINE_ID );
  procedure ENLEVE_DU_MENU_PROGS		( NOL :LINE_ID );
   
  MENU_LIST		: MBAR		:= NO_MBAR;						--| LA BARRE DES MENUS COURANTE
  MENUS_PORT		: GRAF_PORT;								--| POINTEUR AU GRAF_PORT DU MENU MANAGER	
   
  type GENRE_MENU_OBLIGE	is (NO_MENU0, PROGS_MENU, SYSTEM_MENU);						--| PAR 'POS ON A LES ID DES DEUX MENUS OBLIGATOIRES (COMMUTATION PROGRAMME ET MENU SYSTEME)	
  type ELT_MENU_SYSTEME	is (RIEN_SM0, MENU_AU_SUJET_DE);						--| PAR 'POS ON A UN NUMERO D'ITEM STANDARD POUR LE MENU SYSTEME	
  
  MENU_PROGS, MENU_SYSTEM	: MENU;									--| LES DEUX PREMIERS MENUS OBLIGATOIRES (COMMUTATION  PROGRAMME ET SYSTEME)	
  SYS_MENU_PROTECT		: BOOLEAN;								--| S'IL EST A 1 ON NE PEUT PAS UTILISER DE MENUID < 3	
   
  MENU_INTERVAL		: constant SHORT	:= 8;							--| ESPACE APRES LA CHAINE DE MENU ET L'EQUIVALENT CLAVIER S'IL Y EN A UN					--| DEMI ESPACEMENT ENTRE LES CHA"NES DE MENUS	
  START_OFFSET		: constant SHORT	:= 7;							--| ESPACE AVANT LE DEBUT DE LA BARRE DE MENUS	
  EQUIV_WIDTH		: constant SHORT	:= 28;							--| ESPACE POUR UN EQUIVALENT CLAVIER	
   
  MENU_ID_HILITED		: MENU_ID;								--| L'ID DU MENU EN EXERGUE, OU 0 SI RIEN	
  NB_FLASHES		: SHORT;									--| LE NOMBRE D'INVERSIONS DE L'ITEM CHOISI	
  PROG_MENU_VERSION		: NATURAL;								--| NUMERO DE VERSION DU MENU PROGRAMME (SERT A SAVOIR S'IL A CHANGE)
   
  type ACTION_MENU		is ( OP_DRAW, OP_SELECT, OP_CALC );
   
   
  PROGS_STR		: constant STRING	:= '"' & "Finder" & '"';
  SYSTEM_STR		: constant STRING	:= "" & POMME;						--| LEURS CHAINES D'ENTETE MENU	
  SYSTEM_MENU_STR		: constant STRING	:= "Au sujet du bureau";					--| LA CHAINE DE CONTENU DU MENU SYSTEME	
   
--|---------------------------------------------------------------------------------------------------------------------

	procedure			STD_MENU_PROC			( A		:ACTION_MENU;
								  ME		:MENU;
								  CADRE		:RECT;
								  PTTOUCHE	:POINT;
								  TOUCHEE		:in out LINE_ID ) is
begin
  if A = OP_DRAW then
    declare
      MENU_RECT		: RECT	:= CADRE;								--| CADRE EXTERIEUR DU MENU (ENGLOBE LES SURLIGNAGES)
    begin
      MENU_RECT.TOP_LEFT.H := MENU_RECT.TOP_LEFT.H + 1;							--| RENTRER D'UN PIXEL A GAUCHE (DANS LA BORDURE SIMPLE DE GAUCHE)
      MENU_RECT.BOT_RIGHT  := MENU_RECT.BOT_RIGHT - (2,2);							--| RENTRER DE 2 PIXELS (DANS LA BORDURE DOUBLE DU BAS ET DE DROITE)
      ERASE_RECT( MENU_RECT );									--| EFFACER LE RECTANGLE INTERIEUR DU MENU	
      INSET_RECT( MENU_RECT, (-1,-1) );									--| REVENIR VERS L'EXTERIEUR
      FRAME_RECT( MENU_RECT );									--| ET ENCADRER DANS LES COORDONNEES (BORDURE SIMPLE)	
      MOVE_TO   ( (V =>MENU_BAR_HEIGHT + 2,     H =>MENU_RECT.BOT_RIGHT.H) );					--| ALLER SUR LE BORD DROIT SOUS LA BARRE DE MENU
      LINE_TO   ( (V =>MENU_RECT.BOT_RIGHT.V-1, H =>MENU_RECT.BOT_RIGHT.H) );					--| ET DOUBLER LA BORDURE DROITE
      MOVE_TO   ( (V =>MENU_RECT.BOT_RIGHT.V,   H =>MENU_RECT.TOP_LEFT.H+3) );					--| ALLER SUR LE BORD INFERIEUR
      LINE_TO   ( MENU_RECT.BOT_RIGHT );								--| ET DOUBLER LA BORDURE INFERIEURE
           
      declare
        NITEM		: LINE_ID		:= 0;
        LINELENGTH		: NATURAL		:= CHAR'POS( ME.all.all.T(0) );				--| LONGUEUR DE LA CHAINE TITRE DU MENU
        NC		: POSITIVE	:= LINELENGTH + 1;						--| ALLER SUR LA LONGUEUR DE LA PREMIERE CHAINE DE LIGNE (APRES LE TITRE)
        NCARACT		: NATURAL;								--| INDICE DU PREMIER CARACTERE DES 4 DE CARACTERISTIQUES
        STRBASE		: SHORT;
      begin
        loop
          LINELENGTH := CHAR'POS( ME.all.all.T(NC) );							--| LONGUEUR DE LA CHAINE DE LIGNE DU MENU
          if LINELENGTH = 0 then									--| TERMINER SI LA CHAINE EST VIDE
            return;
          end if;
          NITEM   := NITEM + 1;									--| NUMERO DE LA LIGNE
          STRBASE := SHORT( NITEM ) * MENU_LINE_HEIGHT + MENU_BAR_HEIGHT - 4;					--| COORDONNEE V DE DEPART DE LA CHAINE DE LA LIGNE MENU
          MOVE_TO( (V =>STRBASE, H =>MENU_RECT.TOP_LEFT.H + MARK_WIDTH) );					--| Y ALLER EN LAISSANT EN H L'ESPACE GAUCHE ET CELUI D'UNE MARQUE EVENTUELLE
          NCARACT := NC + LINELENGTH + 1;								--| INDICE DU PREMIER DES 4 CARACTERES DE CARACTERISTIQUES EN FIN DE CHAINE
          if ME.all.all.T( NC + 1 ) = '#' then								--| LA CHAINE EST UN '#' (LIGNE DE SEPARATION)
            MOVE( DV => -5, DH => -MARK_WIDTH );								--| SE PLACER SUR LE DEBUT DE LIGNE SEPARATRICE
            LINE( DV =>0, DH =>MENU_RECT.BOT_RIGHT.H - MENU_RECT.TOP_LEFT.H );					--| ET TRACER LA SEPARATION
          else
            declare
              CHNLIGNE	: STRING( 1 .. LINELENGTH );
              MARK		: CHAR			:= ME.all.all.T( NCARACT + 2 );
              EQUIV		: CHAR			:= ME.all.all.T( NCARACT + 1 );
              TEST_GP	: GRAF_PORT		:= GET_PORT;
              TEST_PT	: POINT			:= TEST_GP.all.all.O.PN_STATE.PN_LOC;
                           
            begin
              for N in 1..LINELENGTH loop								--| REPORTER LES CARACTERES DE LA LIGNE
                CHNLIGNE( N ):= ME.all.all.T( NC + N );
              end loop;
              DRAW_STRING( CHNLIGNE );									--| DESSINER LA CHAINE LIGNE
              if MARK /= ASCII.NUL then									--| S'IL Y A UNE LIGNE, SE PLACER AU LIEU DE LA MARQUE ET LA TRACER
                MOVE_TO  ( (V=> STRBASE, H=> MENU_RECT.TOP_LEFT.H+3) );
                DRAW_CHAR( MARK );
              end if;
              if EQUIV /= ASCII.NUL then
                MOVE_TO  ( (V=> STRBASE, H=> MENU_RECT.BOT_RIGHT.H-EQUIV_WIDTH) );				--| S'IL Y A UN RACCOURCI CLAVIER
                DRAW_CHAR( CMD ); DRAW_CHAR( EQUIV );
              end if;
            end;
            if not ME.all.all.E.ENABLED( NITEM ) then
              declare
                EP		: PEN_STATE	:= GET_PEN_STATE;
                ITEMTOP	: SHORT		:= (SHORT(NITEM)-1) * MENU_LINE_HEIGHT + MENU_BAR_HEIGHT;
                TEMP	: RECT		:= (
                    			    (V =>ITEMTOP,			H =>MENU_RECT.TOP_LEFT.H + 1),
					    (V =>ITEMTOP+MENU_LINE_HEIGHT,	H =>MENU_RECT.BOT_RIGHT.H - 2) );
              begin
                PEN_MODE     ( SRC_BIC );
                PEN_PAT      ( PAT_GRAY );
                PAINT_RECT   ( TEMP );
                SET_PEN_STATE( EP );
	    end;
              end if;
            end if;
            NC := NC + LINELENGTH + 5;									--| ALLER SUR LA LONGUEUR DE LA CHAINE DE LIGNE SUIVANTE
          end loop;
        end;
      end;
        
  elsif A = OP_SELECT then
    declare
      NITEM		: LINE_ID		:= 0;
      LEFTSIDE		: SHORT		renames CADRE.TOP_LEFT.H;
      RIGHTSIDE		: SHORT		renames CADRE.BOT_RIGHT.H;
      BOTTOMSIDE		: SHORT		renames CADRE.BOT_RIGHT.V;
    begin
      if PTTOUCHE.V >= MENU_BAR_HEIGHT then
        NITEM := LINE_ID( (PTTOUCHE.V - MENU_BAR_HEIGHT) / MENU_LINE_HEIGHT + 1);				--| ON EST DANS LE MENU, NUMERO DE L'ITEM
      end if;	

      if NITEM /= TOUCHEE then									--| ON EST HORS DE LA LIGNE ALLUMEE
        declare 
          ITEMTOP	: SHORT	:= MENU_LINE_HEIGHT;							--| COORDONNEE HAUTE DE LA LIGNE	
        begin
          if TOUCHEE /= 0 then									--| IL Y AVAIT UNE LIGNE ALLUMEE, L'ETEINDRE	
            ITEMTOP := (SHORT( TOUCHEE ) - 1) * MENU_LINE_HEIGHT + MENU_BAR_HEIGHT;				--| COORDONNEE TOP DE L'ITEM	
            INVERT_RECT( (
			(V =>ITEMTOP,			H =>LEFTSIDE + 1),
			(V =>ITEMTOP + MENU_LINE_HEIGHT,	H =>RIGHTSIDE - 2) ) );			--| ETEINDRE LA LIGNE EN L'INVERSANT
          end if;
          TOUCHEE := 0;										--| REMETTRE A 0 L'INDICATION DE LIGNE ALLUMEE

          if NITEM /= 0 then										--| ON EST DANS LES LIGNES
            ITEMTOP := (SHORT( NITEM ) - 1) * MENU_LINE_HEIGHT + MENU_BAR_HEIGHT;				--| COORDONNEE HAUTE DE LA LIGNE	


            if ITEMTOP < BOTTOMSIDE-1 and ME.all.all.E.ENABLED( NITEM ) then					--| ON EST DANS LES LIGNES ET LA LIGNE REPEREE EST UTILISABLE
              INVERT_RECT( (
			(V =>ITEMTOP,			H =>LEFTSIDE + 1),
			(V =>ITEMTOP + MENU_LINE_HEIGHT,	H =>RIGHTSIDE - 2) ) );			--| ALLUMER CETTE LIGNE
              TOUCHEE := NITEM;									--| RENDRE LE NUMERO DE LIGNE ALLUMEE
            end if;
          end if;
        end;
      end if;

    end;
         
  else null;
  end if;
end	STD_MENU_PROC;

--|---------------------------------------------------------------------------------------------------------------------

--|					INITIALIZING THE MENU MANAGER			

--|---------------------------------------------------------------------------------------------------------------------

--|---------------------------------------------------------------------------------------------------------------------

	function			GET_MINIMAL_BAR			return MBAR is

  SAVED_MBAR	: MBAR	:= MENU_LIST;								--| GARER LA BARRE COURANTE POUR SE SERVIR D' INSERT
  MIN_BAR		: MBAR	:= MBAR( MBARS.NEW_HANDLE( NATURAL(MAX_MENUS) ) );				--| CREER UNE NOUVELLE BARRE AVEC SES EMPLACEMENTS
begin
  SYS_MENU_PROTECT := FALSE;										--| DEPROTEGRER LE MENU SYSTEME POUR POUVOIR Y INSERER QUELQUECHOSE	
  MENU_LIST        := MIN_BAR;									--| METTRE UNE NOUVELLE MENU_LIST POUR LES INSERTIONS	
  MENU_LIST.all.all := (
			PREMIER	=> 1,
			DERNIER	=> 16,
			E	=> (
				LAST_MENU		=> 0,						--| NOMBRE DE MENUS ACCROCHES	
				RIGHT_LAST_MENU	=> START_OFFSET,					--| COORDONNEE HORIZONTALE DE LA DROITE DU DERNIER MENU	
				PROG_MENU_VERSION	=> PROG_MENU_VERSION				--| UTILISE PAR DRAWMENUBAR POUR SAVOIR SI LE MENU PROGRAMME A CHANGE	
			),
			NEXT	=> null,
			T	=> ( others => (	MENU_LEFT	=> 0,
						MNU	=> null
            					)
            		)
		  );
  INSERT_MENU( MENU_PROGS, 0 );									--| INSERER LE PREMIER MENU OBLIGATOIRE (COMMUTATION PROGRAMME)	
  INSERT_MENU( MENU_SYSTEM, 0 );									--| INSERER LE SECOND MENU DANS LA BARRE DES MENUS	
  MENU_LIST        := SAVED_MBAR;									--| RESTAURER LA BARRE D'AVANT L'APPEL	
  SYS_MENU_PROTECT := TRUE;										--| REPROTEGER LE MENU SYSTEME
  return MIN_BAR;

end	GET_MINIMAL_BAR;


--|---------------------------------------------------------------------------------------------------------------------

--|					ALLOCATION ET DESTRUCTION DES MENUS	

--|---------------------------------------------------------------------------------------------------------------------
   
--______________________________________________________________________________________________________________________

	function		NEW_MENU		( NUMBER : MENU_ID; ENTITLED :STRING ) return MENU is

  L_TITRE	: NATURAL	:= ENTITLED'LENGTH;
  M	: MENU	:= MENU( MENS.NEW_HANDLE ( L_TITRE+2 ) );						--| LONGUEUR DU TITRE, TITRE ET UN OCTET DE FIN ASCII.NUL
begin
  M.all.all.E:= (	WIDTH	=> 0,									--| LARGEUR DU MENU
            	HEIGHT	=> 0,									--| HAUTEUR DU MENU
            	ENABLED	=> (TRUE, others => FALSE),							--| TABLES DES AUTORISATIONS DE LIGNE
            	MENU_PROC	=> STD_MENU_PROC'ADDRESS							--| PROCEDURE DE REACTION
            	);
  M.all.all.T( 0 ) := CHAR'VAL( L_TITRE );								--| CARACTERE LONGUEUR
  for NC in ENTITLED'range loop M.all.all.T( NC ) := ENTITLED( NC ); end loop;
  M.all.all.T( L_TITRE + 1 ) := ASCII.NUL;								--| LIGNE DE MENU DE LONGUEUR NULLE (TERMINER LE MENU)
  return M;

end	NEW_MENU;

--______________________________________________________________________________________________________________________

	function		GET_MENU		( RESOURCE_ID :SHORT ) return MENU is

  M	: MENU := MENU( MENS.TO_HDL( KALINDA.RESOURCES.GET_RESOURCE( ('M','E','N','U'), RESOURCE_ID ) ) );		--| ALLER CHERCHER LA RESSOURCE DEMANDEE
  -- HP: HDL;
  PROCID	: ADDRESS	:= TYPES.OFFSET_ADDRESS( M.all.all.E.MENU_PROC, 0 );					--| LE PROC_ID EST MIS A L'ENDROIT DU MENU_PROC DANS LA RESSOURCE
begin
  M.all.all.E.MENU_PROC := STD_MENU_PROC'ADDRESS;								--| ROUTINE PAR DEFAUT	
      --    IF PROCID /= 0 THEN									--| EN CAS DE ROUTINE NON STANDARD	
      --      RESSOURCED_ID( "PROC", PROCID, HP );							--| ALLER CHERCHER LA RESSOURCE DEMANDEE	
      --      M.ALL.ALL.MENU_PROC := HP;								--| PLACER LA POIGNEE DE CETTE PROCEDURE	
      --    END;
  return M;
end	GET_MENU;

--______________________________________________________________________________________________________________________

	procedure		DISPOSE_MENU	( THE_MENU :in out MENU) is

begin
  MENS.DISPOS_HANDLE ( MENS.HDL(THE_MENU) );

end	DISPOSE_MENU;

   
--|---------------------------------------------------------------------------------------------------------------------

--|					FORMING THE MENUS				

--|---------------------------------------------------------------------------------------------------------------------
   
--______________________________________________________________________________________________________________________

			-----------
	procedure		APPEND_MENU		( TO_MENU :in out MENU; DATA :STRING )
is			-----------

  ME		: MENU		renames TO_MENU;
  TH		: NATURAL		:= ME.all.all.T'LENGTH;						--| TAILLE ACTUELLE DE LA TABLE DESCRIPTIVE DU MENU
  NITEM		: LINE_ID		:= LINE_ID( COUNT_M_ITEM( ME ) );					--| NB DE LIGNES EXISTANTES
  I_INSERTION	: NATURAL;
		---------------------
  procedure	PARSE_DATA_AND_APPEND
  is		---------------------
    SAVE_PORT	: GRAF_PORT		:= GET_PORT;
    IC		: POSITIVE		:= DATA'FIRST;
    EM		: MENU_INFO		renames ME.all.all.E;
    T		: MENS.TABLE_ELEMENTS	renames ME.all.all.T;
    C		: CHAR;
  begin
    SET_PORT( MENUS_PORT );
PROCESSITEM:
    loop
      declare
        IITEMLEN	: NATURAL		:= I_INSERTION;							--| INDICE EMPLACEMENT DE L'OCTET DE LONGUEUR DE CHAINE
        ITEMLENGTH	: NATURAL		:= 0;								--| LONGUEUR DE CHAINE DESCRIPTIVE POUR LA LIGNE DE MENU
        ITEMICON	: SBYTE		:= 0;								--| N8 D'ICONE
        ITEMSTYLE	: SBYTE		:= 0;								--| N8 DE STYLE
        ITEMEQUIV	: CHAR		:= ASCII.NUL;							--| CARACTERE D'EQUIVALENT CLAVIER
        ITEMMARK	: CHAR		:= ASCII.NUL;							--| CARACTERE DE MARQUE
        WID	: SHORT		:= MARK_WIDTH + MENU_INTERVAL;					--| LARGEUR DE LA CHAINE AFFICHEE (BLANCS INITIAUX)
        DISABLE,
        HASEQUIV,
        HASMARK	: BOOLEAN		:= FALSE;								--| INDICATEURS
      begin
        I_INSERTION:= I_INSERTION+1;
PROCESSCAR:
        loop
          exit PROCESSCAR when IC > DATA'LAST;								--| SORTIE SI L'ON PASSE HORS DU LIBELLE
          C := DATA( IC );										--| CARACTERE DU LIBELLE
          if C = '#' then										--| CARACTERE INDIQUANT UNE SEPARATION	
            ITEMLENGTH := 1;										--| LA LIGNE DE MENU SEPARATRICE A UNE LONGUEUR UNITE
            I_INSERTION := IITEMLEN + 1;
            T( I_INSERTION ) := C;
            I_INSERTION := I_INSERTION + 1;
            DISABLE:= TRUE;										--| UNE SEPARATION N'EST PAS UTILISABLE
            loop
              IC := IC + 1;										--| INDICE DU CARACTERE SUIVANT SUR LE LIBELLE DE MENU
              if IC >= DATA'LAST then
                ME.all.all.T( IITEMLEN ):= CHAR'VAL( ITEMLENGTH );
                IITEMLEN := I_INSERTION;
                ITEMLENGTH := 0; 
                exit PROCESSCAR;
              end if;
              C := DATA(IC);										--| CARACTERE SUIVANT DU LIBELLE
              exit when (C = ';') or (C = ASCII.CR);							--| SORTIE SUR SEPARATEUR DE LIGNES
            end loop;
            IC:= IC + 1;
            exit PROCESSCAR;
                     
          elsif C = '^' then										--| CARACTERE INDIQUANT UNE ICONE	
            IC := IC + 1; 
            ITEMICON := CHAR'POS( DATA( IC ) );								--| LE CARACTERE DONNE LE CODE D'ICONE
            IC := IC + 1; 
            exit PROCESSCAR when IC >= DATA'LAST;								--| SUIVANT ET TERMINER SI FIN DU LIBELLE
                     
          elsif C = '/' then										--| CARACTERE INDIQUANT UN EQUIVALENT CLAVIER	
            HASEQUIV := TRUE;
            IC := IC + 1; 
            ITEMEQUIV := DATA( IC );									--| LE CARACTERE DONNE LE CODE D'EQUIVALENT
            IC := IC + 1; 
            exit PROCESSCAR when IC >= DATA'LAST;								--| SUIVANT ET TERMINER SI FIN DU LIBELLE
                     
          elsif C = '!' then										--| CARACTERE INDIQUANT UNE MARQUE	
            HASMARK := TRUE;
            IC := IC + 1; 
            ITEMMARK := DATA( IC );
            IC := IC + 1; 
            exit PROCESSCAR when IC >= DATA'LAST;								--| SUIVANT ET TERMINER SI FIN DU LIBELLE
                     
          elsif C = '<' then										--| CARACTERE INDIQUANT UN STYLE	
            IC := IC + 1; 
            ITEMSTYLE := CHAR'POS( DATA(IC) );
            IC := IC + 1; 
            exit PROCESSCAR when IC >= DATA'LAST;								--| SUIVANT ET TERMINER SI FIN DU LIBELLE
                     
          elsif C = '(' then										--| CARACTERE INDIQUANT UNE LIGNE NON UTILISABLE	
            DISABLE := TRUE;
            IC := IC + 1; 
            exit PROCESSCAR when IC >= DATA'LAST;								--| SUIVANT ET TERMINER SI FIN DU LIBELLE
                     
          elsif (C = ';') or (C = ASCII.CR) then								--| FIN D'ITEM	
            IC := IC + 1; 
            exit PROCESSCAR;

          else
            T( I_INSERTION ):= C;									--| CARACTERE CONSTITUTIF DE LA LIGNE DE MENU
            WID := WID + CHAR_WIDTH( C );
            I_INSERTION := I_INSERTION + 1;								--| AVANCER LES INDICES ET LA LONGUEUR
            IC := IC + 1;
            ITEMLENGTH := ITEMLENGTH + 1;
          end if;
        end loop PROCESSCAR;
               
        if ITEMLENGTH = 0 then									--| LONGUEUR NULLE DE LA LIGNE
          T( IITEMLEN ):= CHAR'VAL( 0 ); 								--| ECRIRE CETTE LONGUEUR NULLE
          exit PROCESSITEM;										--| ET SORTIR DE LA BOUCLE DE TRAITEMENT DES LIGNES DU LIBELLE
        end if;
        NITEM := NITEM + 1;										--| UNE LIGNE DE PLUS DANS LE MENU
        if not DISABLE then EM.ENABLED(NITEM):= TRUE; end if;						--| AUTORISER L'ITEM S'IL N'EST PAS DECLARE EXPLICITEMENT NON UTILISABLE	
        T( IITEMLEN ) := CHAR'VAL( ITEMLENGTH );							--| ECRIRE LA LONGUEUR DE LA LIGNE
        T( I_INSERTION ) := CHAR'VAL( ITEMICON );							--| ECRIRE L'OCTET D'ICONE
        T( I_INSERTION + 1 ) := ITEMEQUIV;								--| LE CARACTERE D'EQUIVALENT CLAVIER
        T( I_INSERTION + 2 ) := ITEMMARK;								--| LE CARACTERE DE MARQUE
        T( I_INSERTION + 3 ) := CHAR'VAL( ITEMSTYLE );							--| L'OCTET DE STYLE
        if HASEQUIV then WID:= WID + EQUIV_WIDTH; end if;							--| ACCROITRE LA LARGUER S'IL Y A UN EQUIVALENT CLAVIER MIS A DROITE
        if WID > EM.WIDTH then EM.WIDTH:= WID; end if;							--| LE MENU A LA LARGEUR DE SON PLUS LARGE ELEMENT	
        EM.HEIGHT := EM.HEIGHT + MENU_LINE_HEIGHT;							--| AJOUTER UNE HAUTEUR DE TEXTE SYSTEME AU MENU TOTAL	
        I_INSERTION := I_INSERTION + 4;									--| INDICE PORTE AU DELA DES INDICATEURS
      end;
    end loop PROCESSITEM;
    SET_PORT( SAVE_PORT );

  end	PARSE_DATA_AND_APPEND;
	---------------------
begin
  MENS.SET_HANDLE_SIZE( MENS.HDL( ME ), TH + 5*(DATA'LENGTH + 1) );						--| METTRE A UNE TAILLE MAXIMALE POSSIBLE
  I_INSERTION := TH - 1;										--| ADRESSE DE L'INSERTION (EN FIN DE BLOC ACTUEL AVANT LE CARACTERE NUL DE FIN)	
  PARSE_DATA_AND_APPEND;										--| METTRE LE LIBELLE DANS LE MENU
  MENS.SET_HANDLE_SIZE( MENS.HDL( ME ), I_INSERTION );							--| REMETTRE A LA TAILLE JUSTE NECESSAIRE

end	APPEND_MENU;
	-----------


--______________________________________________________________________________________________________________________

--	procedure		ADD_RES_NAMES		( THE_MENU :in out MENU; THE_TYPE :RES_TYPE ) is
--      begin null;
--      end;

--______________________________________________________________________________________________________________________

	procedure		ADD_RES_NAMES		( THE_MENU :in out MENU; THE_TYPE :RES_TYPE;
						  AFTER_ITEM :LINE_ID ) is
begin null;
end	ADD_RES_NAMES;
   
   
   
--|---------------------------------------------------------------------------------------------------------------------

--|					F O R M I N G    T H E    M E N U    B A R

--|---------------------------------------------------------------------------------------------------------------------

--______________________________________________________________________________________________________________________

	procedure		INSERT_MENU		( THE_MENU :MENU; BEFORE :MENU_ID ) is
       
  MBH		: MBAR_HEAD		renames MENU_LIST.all.all.E;
  T		: MBARS.TABLE_ELEMENTS	renames MENU_LIST.all.all.T;
  LAST_MENU	: MENU_ID			:= MBH.LAST_MENU;						--| NUMERO DU DERNIER MENU ACCROCHE
  AVANT		: MENU_ID			:= THE_END;
begin
  if not (	THE_MENU = NO_MENU									--| MENU NIL
     or else (	SYS_MENU_PROTECT and (AVANT < 3) and (AVANT > 0) )					--| PAS D'INSERTION AVANT LES DEUX PREMIERS MENUS OBLIGATOIRES SAUF PROTECTION LEVEE	
     or else 	LAST_MENU >= MAX_MENUS								--| PLUS DE PLACE
	)
  then 
            	
	--|	RECHERCHER SI ME N'EST PAS DEJA INSERE, OU S'IL N'Y A PAS UN MENU DE MEME ID	
    for IM in 1 .. MBH.LAST_MENU loop
      if T( IM ).MNU = THE_MENU then									--| LE MEME MENU EST DEJA LA, TERMINER
        return;
      end if;
      if IM = BEFORE then AVANT := IM; end if;								--| PROFITER DU PARCOURS POUR REGARDER SI LE NO EST CELUI D'INSERTION	
    end loop;
	--|	THEMENU N'EST PAS INSERE
    declare
      L			: NATURAL		:= CHAR'POS( THE_MENU.all.all.T(0) );				--| LONGUEUR DU TITRE DE MENU
      LARGEURINSEREE	: SHORT		:= 0;							--| LARGEUR DU MENU INSERE	
      DROITEDEBARRE		: SHORT		:= MBH.RIGHT_LAST_MENU;					--| COORDONNEE DROITE EXTREME DES MENUS INSERES	
    begin
      for IC in 1..L loop				--| MESURER LE TITRE
        LARGEURINSEREE := LARGEURINSEREE + CHAR_WIDTH ( THE_MENU.all.all.T(IC) );
      end loop;
      LARGEURINSEREE := LARGEURINSEREE + 2*MENU_INTERVAL;							--| LARGEUR DU MENU INSERE (LARGEUR TITRE MAJOREE DES MARGES)	
      if (AVANT = 0) or (AVANT = 0) then								--| INSERTION EN FIN
        T(LAST_MENU+1):= (MENU_LEFT=> DROITEDEBARRE, MNU=> THE_MENU);						--| INSERER LE MENU ET METTRE LE LEFTM A LA DROITE EXTREME ANCIENNE
      else											--| INSERTION EN MILIEU DE BARRE, DECALER LES MENUSRECS PLACES APRES ET COMPRIS CELUI AYANT BEFOREID	
        for IM in reverse LAST_MENU..AVANT loop								--| POUR TOUS LES MENURECS DERRIERE ET COMPRIS CELUI AVANT LEQUEL ON INSERE	
          T( IM + 1 ):= (T( IM ).MENU_LEFT + LARGEURINSEREE, T( IM ).MNU);					--| REPORTER LE MENU ET LA COORDONNEE GAUCHE DECALEE DE L'INSERTION
        end loop;
        T( AVANT ).MNU := THE_MENU;									--| INSERER LE MENU (LE MENU_LEFT RESTE INTACT)	
      end if;
      MBH.LAST_MENU := LAST_MENU + 1;			--| UN MENU DE PLUS	
      MBH.RIGHT_LAST_MENU := DROITEDEBARRE + LARGEURINSEREE;		--| DECALER LA DROITE EXTREME DES MENUS
    end;
  end if;

end	INSERT_MENU;

--______________________________________________________________________________________________________________________

	procedure			DRAW_MENU_BAR			is

  MBH		: MBAR_HEAD	renames MENU_LIST.all.all.E;
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;							--| CONSERVER LE PORT COURANT
  MENU_RECT	: RECT		:= MENUS_PORT.all.all.O.PORT_RECT;					--| VALEUR INITIALE DU RECT DE BARRE DES MENUS (CORRECT SAUF LE BAS)
begin null;
  if MBH.PROG_MENU_VERSION /= PROG_MENU_VERSION then							--| S'IL Y A DESACCORD ENTRE LES VERSIONS DE MENU PROGRAMME	
    SYS_MENU_PROTECT := FALSE;									--| DEPROTEGER LES MENUS OBLIGATOIRES	
    DELETE_MENU( 1 );										--| RETIRER LE MENU PROGRAMME	
    INSERT_MENU( MENU_PROGS, 2 );									--| REINSERER LE MENU PROGRAMME MODIFE	
    SYS_MENU_PROTECT := TRUE;										--| REPROTEGER LES MENUS OBLIGATOIRES	
    MBH.PROG_MENU_VERSION := PROG_MENU_VERSION;								--| INDIQUER LA NOUVELLE VERSION DE MENU PROGRAMME DANS LA BARRE ACTUELLE	
  end if;
  MENU_RECT.BOT_RIGHT.V := MENU_BAR_HEIGHT-1;								--| REMONTER LE BAS DU MENU_RECT
  SET_PORT ( MENUS_PORT );										--| PASSER AU PORT DU WINDOW MANAGER	
  FILL_RECT( MENU_RECT, PAT_WHITE );									--| REMPLIR LA BARRE DE BLANC
  MOVE_TO  ( (V => MENU_BAR_HEIGHT-1, H => 0) );
  LINE_TO  ( MENU_RECT.BOT_RIGHT - (V => 0, H => 1) );							--| TRACER LA SEPARATION BASSE
  MOVE_TO  ( (V => MENU_BAR_HEIGHT-6, H => START_OFFSET+MENU_INTERVAL) );					--| POSITION DE DEPART POUR TRACER LES TITRES DE MENUS
  for IM in 1..MBH.LAST_MENU loop									--| POUR TOUS LES MENUS
    declare
      T	: MENS.TABLE_ELEMENTS renames MENU_LIST.all.all.T(IM).MNU.all.all.T;
      L	: NATURAL	:= CHAR'POS( T( 0 ) );								--| LONGUEUR DE LA CHAINE TITRE
    begin
      for IC in 1..L loop
        DRAW_CHAR( T( IC ) );
      end loop;
      MOVE( DV => 0, DH => 2*MENU_INTERVAL );								--| LAISSER UN ESPACE STANDARD ENTRE DEUX TITRES DE MENU
    end;
  end loop;
  SET_PORT( SAVE_PORT );										--| PASSER AU PORT DU WINDOW MANAGER	

end	DRAW_MENU_BAR;

--______________________________________________________________________________________________________________________

	procedure			DELETE_MENU			( OF_ID :MENU_ID ) is

  MBH			: MBAR_HEAD		renames MENU_LIST.all.all.E;
  T			: MBARS.TABLE_ELEMENTS	renames MENU_LIST.all.all.T;
  WID, DROITEDUTROUVE	: SHORT;
begin
  if not ( (SYS_MENU_PROTECT and (OF_ID < 3)) or (OF_ID > MBH.LAST_MENU) ) then					--| PAS DE DESTRUCTION D'UN MENU OBLIGATOIRE SAUF PROTECTION LEVEE NI D'UN MENU INEXISTANT	
    if OF_ID = MBH.LAST_MENU then									--| SI LE SUIVANT DU MENU TROUVE EST LA FIN DES MENURECS
      DROITEDUTROUVE := MBH.RIGHT_LAST_MENU;								--| LA DROITE DU TROUVE EST LE RIGHT_LAST_MENU	
    else
      DROITEDUTROUVE := T( OF_ID + 1 ).MENU_LEFT;								--| SINON LA DROITE DU TROUVE EST LA GAUCHE DU SUIVANT	
    end if;
    WID := DROITEDUTROUVE - T( OF_ID ).MENU_LEFT;								--| LARGEUR DE L'EMPLACEMENT DU TITRE DE MENU TROUVE	
    for IM_R in OF_ID+1 .. MBH.LAST_MENU loop								--| DEPLACER EN ARRIERE EN ECRASANT LE MENUREC ENLEVE	
      T( IM_R - 1 ) := ( T( IM_R ).MENU_LEFT - WID, T( IM_R ).MNU );						--| RECOPIER EN ARRIERE, GAUCHE DECALEE, M INTACT
    end loop;
    MBH.LAST_MENU := MBH.LAST_MENU - 1;
    MBH.RIGHT_LAST_MENU := MBH.RIGHT_LAST_MENU - WID;
  end if;

end	DELETE_MENU;

--______________________________________________________________________________________________________________________

	procedure			CLEAR_MENU_BAR			is

  EBM	: MBAR_HEAD	renames MENU_LIST.all.all.E;
begin
  if EBM.LAST_MENU > 2 then										--| S'IL Y A DES MENUS NON OBLIGATOIRES
    EBM.LAST_MENU := 2;
    EBM.RIGHT_LAST_MENU := MENU_LIST.all.all.T(3).MENU_LEFT;						--| IL N'Y A PLUS QUE LES DEUX OBLIGATOIRES, LA DROITE DE LA BARRE EST LA GAUCHE DU 3 IEME MENU
  end if;

end	CLEAR_MENU_BAR;

--______________________________________________________________________________________________________________________

	function			GET_NEW_M_BAR			( MENU_BAR_ID :SHORT ) return MBAR is

  SAVED_MBAR	: MBAR	:= MENU_LIST;								--| GARER LA BARRE ACTUELLE, POUR LA RESTITUER PLUS LOIN
  RETOURNEE	: MBAR;
--    BM	: MENUBAR	:= MENUBAR(RESOURCES.GETRESOURCE( NOM ));
begin
  MENU_LIST := GET_MINIMAL_BAR;									--| REMPLACER LE MENU_LIST PAR UNE BARRE MINIMALE	
--  AI:= AS2(HB^); AI:= AS2(ADR( AI ) + SIZEOF( S2 ) );							--| POINTER LE LAST_MENU ET LES MENU_IDS, PUIS RENDRE LE NOMBRE DE MENUS	
--  FOR NID IN 1..LAST_MENU LOOP
--   AI:= AS2(ADR(AI) + SIZEOF(S2));									--| PRENDRE LE MENU_ID ET MONTER LE POINTEUR	
--    INSERT ( MENURESSOURCE( MENU_ID ), 0 );								--| INSERER	
--  END LOOP;
  RETOURNEE := MENU_LIST;										--| RENDRE LA BARRE CONSTITUEE	
  MENU_LIST := SAVED_MBAR;										--| RESTAURER LA BARRE INITIALEMENT PRESENTE
  return RETOURNEE;	

end	GET_NEW_M_BAR;

--______________________________________________________________________________________________________________________

	function			GET_MENU_BAR			return MBAR is

begin 
  return MENU_LIST;
end	GET_MENU_BAR;

--______________________________________________________________________________________________________________________

	procedure			SET_MENU_BAR			( MB :MBAR ) is
begin 
  if MB /= NO_MBAR then MENU_LIST := MB; end if;

end	SET_MENU_BAR;
   
   
   
--|---------------------------------------------------------------------------------------------------------------------

--|					CHOOSING FROM A MENU

--|---------------------------------------------------------------------------------------------------------------------

--|---------------------------------------------------------------------------------------------------------------------

	procedure			RESET_MENU_WIDTH			is

  T		: MENS.TABLE_ELEMENTS	renames  MENU_PROGS.all.all.T;
  L		: NATURAL			:= CHAR'POS( T( 0 ) );					--| LONGUEUR DU TITRE
  IC		: NATURAL			:= L + 1;							--| INDICE DE LA LONGUEUR DE LA LIGNE 1
  WIDMAX		: SHORT			:= 0;							--| PLUS GRANDE LARGEUR DU MENU
begin
  L := CHAR'POS( T(IC) );										--| LONGUEUR DE LA LIGNE 1
  while L /= 0 loop											--| TANT QUE LE NOM D'ITEM EXISTE
    declare
      WID		: SHORT	:= 0;
    begin
      for IP in IC+1 .. IC+L loop
        WID := WID + CHAR_WIDTH( T( IP ) );								--| CUMULER LA LARGEUR DES CARACTERES
      end loop;
      WID := WID + MARK_WIDTH + MENU_INTERVAL;								--| LARGEUR DE L'EMPLACEMENT POUR LA LIGNE DE MENU RAJOUTEE	
      if WID > WIDMAX then WIDMAX:= WID; end if;								--| PLUS GRANDE LARGEUR EVENTUELLEMENT MISE A JOUR
    end;
    IC := IC + L + 5;										--| ALLER A LA LONGUEUR DE LA LIGNE SUIVANTET	
    L := CHAR'POS ( T( IC ) );
  end loop;
  MENU_PROGS.all.all.E.WIDTH := WIDMAX;									--| LE MENU A LA LARGEUR DE SON PLUS LARGE ELEMENT

end	RESET_MENU_WIDTH;

--|---------------------------------------------------------------------------------------------------------------------

	procedure		COMMUTE_PAR_NUMERO_AU_MENU_PROG		( ANCIENNE :NOYAU.TSK; NUMERO_NEW_TASK :LINE_ID ) is

  T				: MENS.TABLE_ELEMENTS	renames  MENU_PROGS.all.all.T;
  AOLDNOM, ANEWNOM			: NATURAL;
  NEWTITRE			: MENS.TABLE_ELEMENTS (1..255);
  L_OLD_TITLE, L_NEW_TITLE, DECALAGE,
  NBITEMS_AVOIR, TAILLEDEPLACEE,
  NBTCB_APASSER, ADEBUTITEMS, ADST	: NATURAL;
  PREC_TSK, THE_TSK			: NOYAU.TSK;
--  AMSG: AMESSAGEQELEM;
begin
  AOLDNOM := 0;											--| POINTER LE NOM EN TITRE DU MENU	
  ANEWNOM := CHAR'POS( T( AOLDNOM ) ) + 1;								--| POINTER LE PREMIER NOM D'ITEM	
  ADEBUTITEMS := ANEWNOM;										--| CONSERVER LE DEBUT DU BLOC INTERMEDIAIRE A DEPLACER SI LES NOMS SONT DE TAILLE DIFFERENTE	
      
  --|	CHERCHER LE NOM DE L'ITEM CHOISI POUR DEVENIR TITRE ET LE SAUVER	
  NBITEMS_AVOIR := NATURAL( NUMERO_NEW_TASK - 1 );							--| NOMBRE D'ITEMS A PASSER POUR ETRE SUR CELUI DU PROGRAMME AUQUEL ON COMMUTE	
  while NBITEMS_AVOIR > 0 loop
    ANEWNOM := ANEWNOM + CHAR'POS( T( ANEWNOM ) ) + 5;							--| AVANCER DE LA LONGEUR DE CHA"NE PLUS L'OCTET DE LONGUEUR ET LES 4 OCTETS DE BANNIERES	
    NBITEMS_AVOIR := NBITEMS_AVOIR - 1;									--| UN ITEM DE MOINS A VOIR	
  end loop;
  L_OLD_TITLE := CHAR'POS( T( AOLDNOM ) ) - 2;								--| LONGUEUR DU NOM EN TITRE SANS LES GUILLEMETS	
  L_NEW_TITLE := CHAR'POS( T( ANEWNOM ) );
  NEWTITRE( 1 .. L_NEW_TITLE ) := T( ANEWNOM .. ANEWNOM + L_NEW_TITLE );					--| CONSERVER LE NOUVEAU TITRE ECRASE AU DEPLACEMENT DU BLOC INTERMEDIAIRE	
      
  --|	DEPLACER LES ITEMS PRECEDANT CELUI DESTINE A DEVENIR NOUVEAU TITRE	
  DECALAGE := L_NEW_TITLE + 5;									--| LE BLOC INTERMEDIAIRE DES ITEMS EST DEPLACE VERS LA FIN ET ECRASE L'ITEM QUI VA DEVENIR NOUVEAU TITRE	
  ADST     := ADEBUTITEMS + DECALAGE;
  TAILLEDEPLACEE := ANEWNOM - ADEBUTITEMS;
  if TAILLEDEPLACEE /= 0 then
    T( ADST .. ADST + TAILLEDEPLACEE - 1 ) := T( ADEBUTITEMS .. ADEBUTITEMS + TAILLEDEPLACEE - 1 );
  end if;
  --|	METTRE L'ANCIEN TITRE EN PREMIER ITEM	
  ADEBUTITEMS := ADEBUTITEMS + L_NEW_TITLE - L_OLD_TITLE;						--| SI LES NOMS N'ONT PAS LA MEME LONGUEUR, LE DEBUT DES ITEMS EST DECALE	
  ADST := ADEBUTITEMS + 1;									--| ADRESSE DE RECOPIE DE L'ANCIEN TITRE COMME CHA"NE DE PREMIER ITEM	
  T( ADST .. ADST + L_OLD_TITLE - 1 ) := T( AOLDNOM + 2 .. AOLDNOM + 2 + L_OLD_TITLE - 1 );			--| RECOPIER LA CHAINE DE L'ANCIEN TITRE SANS LE PREMIER GUILLEMET COMME CHA"NE DU PREMIER ITEM	
  T( ADEBUTITEMS ) := CHAR'VAL ( L_OLD_TITLE );							--| METTRE LA LONGUEUR DE L'ANCIEN TITRE COMME LONGUEUR DU PREMIER ITEM (APRES RECOPIE DES CARACTERES)	
  T( ADST + L_OLD_TITLE .. ADST + L_OLD_TITLE + 3 ) := (others => ASCII.NUL);				--| METTRE 4 OCTETS D'INDICATEURS A 0 POUR LE PREMIER ITEM	
      
  --|	PLACER LE NOUVEAU TITRE	
  T( AOLDNOM ) := CHAR'VAL( L_NEW_TITLE + 2 );							--| METTRE LA LONGUEUR DU TITRE COMME CELLE DU NOUVEAU NOM AVEC LES GUILLEMETS	
  ADST := AOLDNOM + 2;										--| ADRESSE DE RECOPIE DU NOUVEAU TITRE (APRES LE PREMIER GUILLEMET ET L'OCTET DE LONGUEUR)	
  T( ADST .. ADST + L_NEW_TITLE ) := NEWTITRE( 1 .. L_NEW_TITLE );
  T( ADST + L_NEW_TITLE ) := '"';								--| METTRE LE GUILLEMET DE FIN DE TITRE	
      
  RESET_MENU_WIDTH;										--| SETHANDLESIZE LA LARGEUR DU MENU SUIVANT LES CHA"NES QUI Y SONT	
  PROG_MENU_VERSION := PROG_MENU_VERSION + 1;							--| INDIQUER QUE LE MENU PROGRAMME A CHANGE	
      
  --|	REORDONNER LES TACHES QUI PEUVENT INTERAGIR POUR REFLETER LE NOUVEL ORDRE DU MENU PROGRAMME	
  PREC_TSK := NO_TSK;
  THE_TSK  := GLOBALES.INTERACTABLES;
  NBTCB_APASSER := NATURAL( NUMERO_NEW_TASK ) - 1;							--| NOMBRE DE TCBS A PASSER POUR ETRE SUR CELUI DU PROGRAMME AUQUEL ON COMMUTE	
  while NBTCB_APASSER > 0 loop
    PREC_TSK := THE_TSK;
    THE_TSK  := GLOBALES.GLOBS( GADR( THE_TSK ) ).NEXT_INTERACTABLE;
    NBTCB_APASSER := NBTCB_APASSER - 1;
  end loop;
  GLOBALES.CANDIDATE_INTERACTIVE := THE_TSK;							--| LA TACHE TROUVEE EST MISE COMME CANDIDATE REMPLAçANT LA TACHE INTERACTIVE COURANTE	
  if PREC_TSK /= NO_TSK then									--| ELLE EST RETIREE DE LA LISTE DES TACHES QUI PEUVENT INTERAGIR
    GLOBALES.GLOBS( GADR( PREC_TSK ) ).NEXT_INTERACTABLE := GLOBALES.GLOBS( GADR( THE_TSK ) ).NEXT_INTERACTABLE;--| (ELLE SERA MISE EN TACHE INTERACTIVE AU _GETOSEVENT DU MESSAGE DE MISE EN ARRIERE PLAN	
  else
    GLOBALES.INTERACTABLES := GLOBALES.GLOBS( GADR( THE_TSK ) ).NEXT_INTERACTABLE;
  end if;
      
      --  AMSG := _GETMESSAGE; AMSG^.WHAT:= ENARRIEREPLAN;			--| ON PREPARE IMMEDIATEMENT UN MESSAGE DE PASSAGE EN AVANT PLAN POUR CETTE CANDIDATE	
      --  ERR := _SENDINTERRUPTMSG(@TASKINTERACTIVE^.EVENTQUEUE, AQELEM(AMSG));		--| ENVOYER A LA NOUVELLE TACHE INTERACTIVE	
      --
      --  AMSG := _GETMESSAGE; AMSG^.WHAT := ENAVANTPLAN;			--| ON PREPARE IMMEDIATEMENT UN MESSAGE DE PASSAGE EN AVANT PLAN POUR CETTE CANDIDATE	
      --  ERR:= _SENDINTERRUPTMSG(@CANDIDATEINTERACTIVE^.EVENTQUEUE, AQELEM(AMSG));	--| ENVOYER A LA NOUVELLE TACHE INTERACTIVE	
         null;
end	COMMUTE_PAR_NUMERO_AU_MENU_PROG;


--______________________________________________________________________________________________________________________

				-----------
	function			MENU_SELECT			( START_PT :POINT ) return COORD
is				-----------

  SAVE_PORT		: GRAF_PORT	:= GET_PORT;						--| GARER LE PORT COURANT (ON VA PASSER AU PORT DES MENUS)
  EBM			: MBAR_HEAD	renames MENU_LIST.all.all.E;					--| CONTENU DE LA BARRE DES MENUS
  LAST_MENU		: MENU_ID		:= EBM.LAST_MENU;						--| NUMERO DU DERNIER MENU ACCROCHE
  HOT_POINT		: POINT		:= START_PT;
  NOLI			: LINE_ID		:= 0;							--| ON DEMARRE SUR LA LIGNE DE TITRE DE MENU
  RIGHT_SIDE		: SHORT;	
  IMT			: MENU_ID;
  IANCIENMT		: MENU_ID;

		-----------
  function	NUMERO_MENU ( POINTTOUCHE :POINT ) return MENU_ID
  is		-----------
  begin
    if POINTTOUCHE.H <= EBM.RIGHT_LAST_MENU then								--| ON DOIT ETRE DANS LES TITRES DE MENUS
      RIGHT_SIDE := EBM.RIGHT_LAST_MENU;
      for IM in reverse 1 .. EBM.LAST_MENU loop								--| TESTER TOUS LES MENUS
        declare
	G 	 : SHORT		:= MENU_LIST.all.all.T( IM ).MENU_LEFT;					--| COORDONNEE DE LA GAUCHE DU MENU CONSIDERE
        begin
          if POINTTOUCHE.H > G then									--| SI LE POINT EST A DROITE DU COTE GAUCHE, PRENDRE L'INDICE ET SORTIR
            return MENU_ID( IM );
          end if;
          RIGHT_SIDE := G;										--| DECALER LE COTE DROIT SUR LA GAUCHE
        end;	
      end loop;
    end if;
    return 0;											--| AUCUN MENU TOUCHE (TROP A DROITE OU TROP A GAUCHE)
  end	NUMERO_MENU;
	-----------
begin
  IMT := NUMERO_MENU( HOT_POINT );
  IANCIENMT := IMT;
  GLOBALES.CARET_MENU_STOPPED := TRUE;									--| EMPECHER TOUT CLIGNOTEMENT DE CARET	
  SET_PORT( MENUS_PORT );										--| PASSER AU PORT DU MENU MANAGER	
				--|	RECHERCHER LE MENUREC DANS LEQUEL EST LE POINT	
SUIVIPOSTCLIQUE:
  loop												--| BOUCLE DE SUIVI DU LIEU DE LA SOURIS
    if IMT = 0 then											--| LORSQUE IMT EST NUL (SORTIE A DROITE OU A GAUCHE DES MENUS SUR LA BARRE)
      HOT_POINT := EVENTS.GET_MOUSE;									--| SUIVRE LA SOURIS	
      if HOT_POINT.V < MENU_BAR_HEIGHT then								--| ON EST SUR LA BARRE DES MENUS
        IMT := NUMERO_MENU( HOT_POINT );								--| DETERMINER L'INDICE DE MENU (S'IL EST NON NUL ON DEROULERA ETC...
      end if;
               
    else												--| IL Y A UN TITRE DE MENU CHOISI
            
MENUVALIDE:
      declare
        HOOK		: MENU_HOOK	renames MENU_LIST.all.all.T( IMT );				--| LE CROCHET DE MENU TROUVE
        LEFT_SIDE		: SHORT		:= HOOK.MENU_LEFT;						--| LIMITE GAUCHE DU MENUREC TROUVE
        MNU		: MENU		renames HOOK.MNU;						--| SON MENU TROUVE
        MINFO		: MENU_INFO	:= MNU.all.all.E;						--| L'ENREGISTREMENT CORRESPONDANT
        SAVE_RECT		: RECT		:= (   (0, 0),  (V =>MINFO.HEIGHT + 2, H =>MINFO.WIDTH + 3)   );	--| RECTANGLE D'IMAGE SAUVEGARDE SOUS MENU
        MENU_RECT		: RECT		:= SAVE_RECT;						--| RECTANGLE CONTOUR DU MENU, SERA DECALE
        RECTTETE		: RECT		:= (
				(V =>1, H =>LEFT_SIDE), (V =>MENU_BAR_HEIGHT - 1, H =>RIGHT_SIDE) );		--| RECTANGLE DE TETE DE MENU
        SAVE		: BITS_PLANE( 0 .. MINFO.HEIGHT + 1 , 0 .. MINFO.WIDTH + 2 );
        SAVE_BITS		: DRAW.BIT_MAP := (								--| IMAGE DE SAUVEGARDE
					SAVE'ADDRESS,
					(MINFO.WIDTH + 3 + 7) / 8,
					SAVE_RECT
					);
                  		
        procedure MPROC ( A :ACTION_MENU; ME :MENU; CADRE :RECT;  HIT_PT :POINT; WHICH_ITEM :in out LINE_ID );
                  pragma INTERFACE ( ADA, MPROC ); for MPROC use at MINFO.MENU_PROC;
                        
        procedure DEROULER is
        begin
          COPY_BITS( GLOBALES.SCREEN_BITMAP, SAVE_BITS, MENU_RECT, SAVE_RECT, SRC_COPY, null );			--| RECOPIER LES POINTS
          MPROC( OP_DRAW, MNU, MENU_RECT, HOT_POINT, NOLI );						--| DESSINER LE MENU
        end DEROULER;
               
        procedure REENROULER is
        begin
          COPY_BITS( SAVE_BITS, GLOBALES.SCREEN_BITMAP, SAVE_RECT, MENU_RECT, SRC_COPY, null );			--| RESTAURER LE DESSOUS DU MENU
        end REENROULER;
               
      begin
        OFFSET_RECT( MENU_RECT, (V=> MENU_BAR_HEIGHT, H=> LEFT_SIDE) );					--| RECTANGLE CONTOUR DU MENU
        INVERT_RECT( RECTTETE );									--| RECTANGLE DE L'ENTETE DE MENU CONCERNEE INVERSE POUR L'ALLUMER (MISE EN NOIR)	
                 
        if MINFO.HEIGHT /= 0 then									--| DESCENDRE LE MENU S'IL A UNE HAUTEUR NON NULLE
          DEROULER;
        end if;
               
SUIVIDESDEPLACEMENTS:
        declare
          FIND_ACTION	: BOOLEAN;
        begin

SUIVIAPRESDEROULE:
          loop
            FIND_ACTION := not EVENTS.WAIT_MOUSE_UP;
            exit SUIVIAPRESDEROULE when FIND_ACTION;							--| SORTIE SI LE BOUTON EST REMONTE ET RETIRER CET EVENEMENT	
            HOT_POINT := EVENTS.GET_MOUSE;								--| SUIVRE LA SOURIS	

            if HOT_POINT.V < MENU_BAR_HEIGHT then								--| ON EST SUR LA BARRE DES MENUS
              if NOLI /= 0 then									--| ON EST REVENU D'UNE LIGNE DE MENU QU'IL FAUT DONC ETEINDRE
                MPROC( OP_SELECT, MNU, MENU_RECT, HOT_POINT, NOLI );						--| POUR L'EXTINCTION DE LA LIGNE ALLUMEE LORS DE L'EXCURSION SOUS LA BARRE DE MENU	
                NOLI := 0;										--| ON EST SUR LA LIGNE DE TITRE
              end if;
              IMT := NUMERO_MENU( HOT_POINT );
              exit SUIVIAPRESDEROULE when IMT /= IANCIENMT;							--| ON A CHANGE DE TITRE DE MENU	

            else
              MPROC( OP_SELECT, MNU, MENU_RECT, HOT_POINT, NOLI );						--| ALLUMER LA LIGNE CHOISIE	
            end if;
          end loop SUIVIAPRESDEROULE;
                  
          if FIND_ACTION and (NOLI /= 0) then
            for I in 1 .. 2 * NB_FLASHES loop								--| NB_FLASHES EXTINCTIONS/REALLUMAGE
              declare
                TOFLASH	: LINE_ID	:= 0;								--| POUR LA VARIABLE IN OUT DE MP
              begin
                MPROC( OP_SELECT, MNU, MENU_RECT, HOT_POINT, TOFLASH );					--| POUR L'EXTINCTION EVENTUELLE D'UN ITEM ALLUME LORS D'UNE EXCURSION SOUS LA BARRE DE MENU	
                delay( 0.04 );									--| PETITE ATTENTE
              end;
            end loop;
          end if;
                     
          if MINFO.HEIGHT /= 0 then									--| REMONTER LE MENU S'IL A UNE HAUTEUR NON NULLE (ON EST SORTI DE SON ENTETE)
            REENROULER;
          end if;
                     
          if not FIND_ACTION then									--| REMETTRE L'ENTETE EN NORMAL CAR ON A CHANGE DE MENU
            INVERT_RECT( RECTTETE );
         end if;
                  
          exit SUIVIPOSTCLIQUE when FIND_ACTION;								--| SI LE BOUTON EST REMONTE, FIN DE BOUCLE, ON VA RENDRE LE RESULTAT ET SORTIR
          IANCIENMT := IMT;										--| METTRE L'INDICATEUR D'ANCIEN MENU A CELUI TROUVE	
        end SUIVIDESDEPLACEMENTS;
      end MENUVALIDE;
            
    end if;
  end loop SUIVIPOSTCLIQUE;
      
  if NOLI = 0 or else not MENU_LIST.all.all.T(IMT).MNU.all.all.E.ENABLED(NOLI) then				--| PAS TROUVE D'ITEM OU PAS AUTORISE
    MENU_ID_HILITED := IMT;										--| METRE A JOUR L'ID DU MENU EN EXERGUE
    HILITE_MENU( 0 );
    IMT := 0; NOLI := 0;
  end if;	
  MENU_ID_HILITED := IMT;										--| METRE A JOUR L'ID DU MENU EN EXERGUE
      
  if IMT = 1 then											--| MENU PROGRAMME INTERCEPTE ICI	
    HILITE_MENU( 0 );
    if NOLI /= 0 then
      COMMUTE_PAR_NUMERO_AU_MENU_PROG( NOYAU.CUR_TSK, NOLI );						--| SI L'ON A CHOISI UN PROGRAMME, ON Y COMMUTE
    end if;	
    IMT := 0;											--| POUR LE PROGRAMME QUI A APPELE CHOIXMENU IL NE S'EST RIEN PASSE	
  end if;
      
  SET_PORT( SAVE_PORT );										--| REVENIR AU PORT SAUVE	
  GLOBALES.CARET_MENU_STOPPED:= FALSE;									--| AUTORISER LE CLIGNOTEMENT DE CARET	
  return (IMT, NOLI);										--| RENDRE LE NO DE MENU ET CELUI DE LIGNE

end	MENU_SELECT;
	-----------

--______________________________________________________________________________________________________________________

	function			MENU_KEY			( CH :CHAR ) return COORD is

  EBM		: MBAR_HEAD	renames MENU_LIST.all.all.E;						--| CONTENU DE LA BARRE DES MENUS
  LAST_MENU	: MENU_ID		:= EBM.LAST_MENU;							--| NUMERO DU DERNIER MENU ACCROCHE
  NOM		: MENU_ID		:= 0;								--| NO DE MENU A RENDRE (INITIALEMENT 0, PAS DE MENU CHOISI)
  NOLI		: LINE_ID		:= 0;								--| NUMERO DE LIGNE DE MENU (INITIALEMENT LIGNE TITRE)	
begin null;
TRAITEMENU:
  for NMENU in 1..EBM.LAST_MENU loop
    declare
      M		: MENU		renames MENU_LIST.all.all.T( NMENU ).MNU;
      EM		: MENU_INFO	:= M.all.all.E;
      IC		: NATURAL		:= 0;
      L		: NATURAL		:= CHAR'POS( M.all.all.T( IC ) );					--| LONGUEUR DE LA CHAINE LIGNE (LONGUEUR DU TITRE INITIALEMENT)
    begin
      IC := IC + L + 1;										--| LONGUEUR DE LA CHAINE TITRE ET PASSER AU DELA
TRAITELIGNES:
      loop
        L := CHAR'POS( M.all.all.T( IC ) ); 
        exit TRAITELIGNES when L = 0;									--| LONGUEUR DE LA CHAINE DE LA LIGNE MENU ; SORTIR SI LIGNE DE LONGUEUR NULLE, ON EST ARRIVE A LA FIN DU MENU	
        NOLI := NOLI + 1;										--| LIGNE SUIVANTE	
        if M.all.all.T( IC + L + 2 ) = CH then								--| EQUIVALENT CLAVIER CORRESPONDANT AU CARACTERE PASSE
EQUIV:
          declare
            RIGHT_SIDE	: SHORT;
          begin
            if NMENU = LAST_MENU then									--| POUR LE DERNIER MENU LE COTE DROIT EST LA DROITE DE LA BARRE
              RIGHT_SIDE := EBM.RIGHT_LAST_MENU;
            else											--| POUR LES AUTRES LE COTE DROIT EST LA GAUCHE DU MENU SUIVANT
              RIGHT_SIDE:= MENU_LIST.all.all.T( NMENU + 1 ).MENU_LEFT;
            end if;
            declare
              SAVE_PORT	: GRAF_PORT	:= GET_PORT;
              TEMP		  : RECT	:= (
					(V =>1, H =>MENU_LIST.all.all.T( NMENU ).MENU_LEFT),
					(V =>MENU_BAR_HEIGHT-1, H =>RIGHT_SIDE)
				);
            begin											--| PASSER AU PORT DU MENUMANAGER, INVERSER LE RECTANGLE DE MENU, RESTAURER LE PORT ANTERIEUR
              SET_PORT   ( MENUS_PORT );
              INVERT_RECT( TEMP );
              SET_PORT   ( SAVE_PORT );
            end;	
          end EQUIV;
          NOM := NMENU;
          exit TRAITEMENU;
        end if;
        IC := IC + L + 5;										--| PASSER AU DEBUT DE LA LIGNE SUIVANTE	
      end loop TRAITELIGNES;										--| REGARDER LA LONGUEUR DE LA CHA"NE D'ITEM
    end;
  end loop TRAITEMENU;
  MENU_ID_HILITED := NOM;										--| LE MENU EN EXERGUE EST CELUI TROUVE (OU 0)
  return (NOM, NOLI);										--| RENDRE LE NO DE MENU

end	MENU_KEY;


--______________________________________________________________________________________________________________________

	procedure		HILITE_MENU		( OF_ID :MENU_ID ) is

begin
  if OF_ID /= MENU_ID_HILITED then									--| AUTRE MENU QUE CELUI DEJA ALLUME
    declare
      SAVE_PORT		: GRAF_PORT	:= GET_PORT;						--| CONSERVER LE PORT COURANT
      EBM			: MBAR_HEAD	renames MENU_LIST.all.all.E;					--| CONTENU DE LA BARRE DES MENUS
      A_TRAITER		: MENU_ID		:= MENU_ID_HILITED;						--| ON DOIT D'ABORD TRAITER LE MENU EN EXERGUE (POUR L'ETEINDRE)
    begin
      SET_PORT( MENUS_PORT );										--| PASSER AU PORT MENUS
      if A_TRAITER = 0 then										--| S'IL N'Y A PAS DE MENU EN EXERGUE (A ETEINDRE)
        if OF_ID <= EBM.LAST_MENU then
          A_TRAITER := OF_ID;										--| SI LE NO EST VALIDE LE PRENDRE A TRAITER
        else 
          goto FIN;											--| SINON SORTIR
        end if;
      end if;	
TRAITEEXERGUEPUISNO:
      loop
        declare
          DROITE		: SHORT		:= EBM.RIGHT_LAST_MENU;					--| LIMITE GAUCHE DE COMPARAISON INITIALE (PRISE COMME DROITE DU DERNIER MENU)	
          GAUCHE		: SHORT;
        begin
CHERCHETRAITER:
          for IM in reverse 1 .. EBM.LAST_MENU loop							--| BOUCLE POUR TROUVER LE MENU A TRAITER
            GAUCHE := MENU_LIST.all.all.T( IM ).MENU_LEFT;							--| PRENDRE LE COTE GAUCHE	
            if IM = A_TRAITER then									--| ON A TROUVE LE MENU A TRAITER
              INVERT_RECT( ((V=> 1,H=> GAUCHE), (V=> MENU_BAR_HEIGHT-1, H=> DROITE)) );				--| INVERSER LE RECTANGLE DU TITRE DE MENU
              if A_TRAITER = MENU_ID_HILITED then								--| ON A TRAITE LE MENU EN EXERGUE
                MENU_ID_HILITED := 0;									--| IL N'Y EN A PLUS
                if (OF_ID = 0) or else (OF_ID > EBM.LAST_MENU) then 
                   goto FIN;										--| SI NO EST 0 OU NE CORRESPOND A AUCUN MENU SORTIR (ON A ETEINT L'EXERGUE)
	      end if;
                A_TRAITER := OF_ID;									--| ON DOIT TRAITER CELUI MENTIONNE
                exit CHERCHETRAITER;
              else											--| ON A TRAITE CELUI MENTIONNE
                MENU_ID_HILITED := OF_ID;								--| INDIQUER QU'IL EST EN EXERGUE
                goto FIN;	
              end if;
            end if;
            DROITE := GAUCHE;										--| LE COTE DROIT EST L'ANCIENNE GAUCHE
          end loop CHERCHETRAITER;
        end;
      end loop TRAITEEXERGUEPUISNO;
<<FIN>>
      SET_PORT( SAVE_PORT );										--| REMETTRE LE PORT PRECEDENT	
    end;
  end if;

end	HILITE_MENU;
   
   
   
--|---------------------------------------------------------------------------------------------------------------------

--|				CONTROLLING THE APPEARANCE OF ITEMS			

--|---------------------------------------------------------------------------------------------------------------------
   
--______________________________________________________________________________________________________________________

	procedure			SET_ITEM			( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :STRING ) is

begin null;
end	SET_ITEM;

--______________________________________________________________________________________________________________________

	procedure			GET_ITEM			( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :in out STR255 ) is

begin 
 ITEM_STRING.LEN := 0;
end	GET_ITEM;

--______________________________________________________________________________________________________________________

	procedure			DISABLE_ITEM		( IN_MENU :MENU; ITEM :LINE_ID ) is
begin
  IN_MENU.all.all.E.ENABLED(ITEM):= FALSE;
end	DISABLE_ITEM;

--______________________________________________________________________________________________________________________

	procedure			ENABLE_ITEM		( IN_MENU :MENU; ITEM :LINE_ID ) is
begin
  IN_MENU.all.all.E.ENABLED(ITEM):= TRUE;
end	ENABLE_ITEM;
   
--|---------------------------------------------------------------------------------------------------------------------

	function			INDICE_DES_INDICATEURS		( ME :MENU; NOL :LINE_ID ) return NATURAL is

  L	: NATURAL		:= CHAR'POS ( ME.all.all.T( 0 ) );						--| LONGUEUR DE LA CHAINE TITRE DU MENU
  IC	: NATURAL		:= L + 1;									--| NUMERO DU PREMIER CARACTERE DE LA PREMIERE LIGNE DE MENU
  NB	: LINE_ID		:= 0;									--| NOMBRE DE LIGNES DE MENU
  NLIGNE	: LINE_ID		:= 1;
begin
  loop												--| BOUCLE SUR LES LIGNES DU MENU
    L := CHAR'POS ( ME.all.all.T(IC) );									--| LONGUEUR DE LA LIGNE DE MENU EN COURS
    exit when L = 0;										--| LA LIGNE VIDE MARQUE LA FIN DU MENU, TERMINER
    if NLIGNE = NOL then
      return IC + L + 1;										--| INDICATEURS EN FIN DE LIGNE (APRES OCTET DE LONGUEUR ET CARACTERES AFFICHES)
    end if;
    NLIGNE := NLIGNE + 1;										--| UNE LIGNE DE PLUS
    IC := IC + L + 5;										--| PASSER AU DEBUT DE LA LIGNE SUIVANTE
  end loop;
  return 0;											--| RIEN TROUVE

end	INDICE_DES_INDICATEURS;

--______________________________________________________________________________________________________________________

	procedure			CHECK_ITEM			( IN_MENU :MENU; ITEM :LINE_ID; CHECKED :BOOLEAN ) is

  II		: NATURAL		:= INDICE_DES_INDICATEURS( IN_MENU, ITEM );
  C		: CHAR		:= ASCII.NUL;
begin
  if II /= 0 then
    if CHECKED then
      C := COCHE; 
    end if;
    IN_MENU.all.all.T( II + 2 ) := C;									--| TROISIEME CARACTERE DES INDICS
  end if;

end	CHECK_ITEM;

--______________________________________________________________________________________________________________________

	procedure			SET_ITEM_MARK		( IN_MENU :MENU; ITEM :LINE_ID; MARK_CHAR :CHAR ) is

  II		: NATURAL		:= INDICE_DES_INDICATEURS( IN_MENU, ITEM );
begin 
  if II /= 0 then
    IN_MENU.all.all.T( II + 2 ) := MARK_CHAR;								--| TROISIEME CARACTERE DES INDICS
  end if;

end	SET_ITEM_MARK;

--______________________________________________________________________________________________________________________

	function			GET_ITEM_MARK		( IN_MENU :MENU; ITEM :LINE_ID ) return CHAR is

  II		: NATURAL		:= INDICE_DES_INDICATEURS( IN_MENU, ITEM );
begin 
  if II /= 0 then 
    return IN_MENU.all.all.T( II + 2 );									--| TROISIEME CARACTERE DES INDICS
  else 
    return ASCII.NUL;
  end if;
end	GET_ITEM_MARK;

--______________________________________________________________________________________________________________________

	procedure			SET_ITEM_ICON		( IN_MENU :MENU; ITEM :LINE_ID; ICON :UBYTE ) is

  II		: NATURAL		:= INDICE_DES_INDICATEURS( IN_MENU, ITEM );
begin
  if II /= 0 then
    IN_MENU.all.all.T( II ):= CHAR'VAL( ICON );								--| PREMIER CARACTERE DES INDICS
  end if;

end	SET_ITEM_ICON;

--______________________________________________________________________________________________________________________

	function			GET_ITEM_ICON		( IN_MENU :MENU; ITEM :LINE_ID ) return UBYTE is

  II		: NATURAL		:= INDICE_DES_INDICATEURS( IN_MENU, ITEM );
begin 
  if II /= 0 then 
    return CHAR'POS ( IN_MENU.all.all.T( II ) );								--| PREMIER CARACTERE DES INDICS
  end if;
  return 0;

end	GET_ITEM_ICON;

--______________________________________________________________________________________________________________________

	procedure			SET_ITEM_STYLE		( IN_MENU :MENU; ITEM :LINE_ID; CH_STYLE :STYLE ) is

  II		: NATURAL		:= INDICE_DES_INDICATEURS( IN_MENU, ITEM );
  function EN_CHAR is new UNCHECKED_CONVERSION( DRAW.STYLE, CHAR );
begin
  if II /= 0 then
    IN_MENU.all.all.T( II + 3 ) := EN_CHAR( CH_STYLE );							--| QUATRIEME CARACTERE DES INDICS
  end if;

end	SET_ITEM_STYLE;

--______________________________________________________________________________________________________________________

	function			GET_ITEM_STYLE			( IN_MENU :MENU; ITEM :LINE_ID ) return DRAW.STYLE is

  II		: NATURAL		:= INDICE_DES_INDICATEURS( IN_MENU, ITEM );
  function EN_STYLE is new UNCHECKED_CONVERSION( CHAR, DRAW.STYLE);
begin
  return EN_STYLE( IN_MENU.all.all.T( II + 3 ) );								--| QUATRIEME CARACTERE DES INDICS

end	GET_ITEM_STYLE;
   
   
   
--|---------------------------------------------------------------------------------------------------------------------

--|					MISCELLANEOUS ROUTINES			

--|---------------------------------------------------------------------------------------------------------------------

--______________________________________________________________________________________________________________________

	procedure			CALC_MENU_SIZE			( THE_MENU :MENU ) is
begin null;
end	CALC_MENU_SIZE;

--______________________________________________________________________________________________________________________

	function			COUNT_M_ITEM			( THE_MENU :MENU ) return SHORT is

  L	: NATURAL		:= CHAR'POS( THE_MENU.all.all.T( 0 ) );						--| LONGUEUR DE LA CHAINE TITRE DU MENU
  IC	: NATURAL		:= L + 1;									--| NUMERO DU PREMIER CARACTERE DU CONTENU DE MENU
  NB	: SHORT		:= 0;									--| NOMBRE DE LIGNES DE MENU
begin
  loop												--| BOUCLE SUR LES LIGNES DU MENU
    L:= CHAR'POS( THE_MENU.all.all.T( IC ) );								--| LONGUEUR DE LA LIGNE DE MENU EN COURS
    if L = 0 then 
      return NB;
    end if;											--| LA LIGNE VIDE MARQUE LA FIN DU MENU, TERMINER
    NB := NB + 1;											--| LIGNE NON VIDE, UNE DE PLUS
    IC := IC + L + 5;										--| PASSER AU DEBUT DE LA LIGNE SUIVANTE (1 OCTET DE LONGUEUR ET 4 D'INDICS)
  end loop;

end	COUNT_M_ITEM;

--______________________________________________________________________________________________________________________

	function			GET_M_HDL				( M :MENU_ID ) return MENU is
begin
  return null;
end	GET_M_HDL;

--______________________________________________________________________________________________________________________

	procedure			FLASH_MENU_BAR			( M :MENU_ID) is

begin
  if M = 0 then
    declare
      SAVE_PORT	: GRAF_PORT	:= GET_PORT;							--| CONSERVER LE PORT COURANT
      TMP	: RECT	:= MENUS_PORT.all.all.O.PORT_RECT;							--| TOP_LEFT ET BOT_RIGHT.H DE LA BARRE EN HAUT D'ECRAN
    begin
      SET_PORT ( MENUS_PORT );									--| PASSER AU PORT MENUS
      TMP.BOT_RIGHT.V := MENU_BAR_HEIGHT - 1;								--| METTRE LE BAS DE TEMP SUR LE BAS DE LA BARRE DES MENUS
      INVERT_RECT ( TMP );										--| INVERSER TOUTE LA BARRE
      SET_PORT ( SAVE_PORT );										--| REVENIR AU PORT PRECEDENT
    end;
  else HILITE_MENU ( M );										--| NUMERO DE MENU DONNE, ALLUMER CELUI-CI SEULEMENT
  end if;

end	FLASH_MENU_BAR;

--______________________________________________________________________________________________________________________

       procedure SET_MENU_FLASH ( COUNT :SHORT ) is
begin
         NB_FLASHES := COUNT;

end	SET_MENU_FLASH;
   
   
   
   --|##############################################################################################
   --|	ROUTINES INTERNES				
   --|##############################################################################################
      --|-------------------------------------------------------------------------------------------
      --|	PROCEDURE AJOUTE_AU_MENU_PROGS			
       procedure AJOUTE_AU_MENU_PROGS (TID: NOYAU.TSK) is
      --  SAVE_PORT:	GRAF_PORT	:= PORTCOURANT;
      --  ANOMNEWPROG: ACHN;
      --  OLDLENGTH, NEWLENGTH, OFFSETOLDNOM, OFFSETDATA, DELTA, TDEPLACEE, OLDHMPROGSSIZE: S4;
      --  ASRC, ADST: ADR; ANOMOLDPROG: ACHN; WID: S2;
      begin
      --  PORTCOURANT( MENUS_PORT );				--| POUR LE _STRINGWIDTH AVEC POLICE DES MENUS	
      --
      --  NEWLENGTH:= LENGTH(ATASK^.TASKJOB^.NOMPROGRAMME);			--| LONGUEUR DU NOUVEAU NOM A METTRE COMME TITRE DU MENU	
      --  ANOMOLDPROG:= @MENU_PROGS^^.MENUTITLE;			--| ADRESSE DU NOM DE TITRE ACTUEL DU MENU (NOM DE PROGRAMME AVEC GUILLEMETS)	
      --  WID:= _STRINGWIDTH(ANOMOLDPROG) + MARK_WIDTH + MENU_INTERVAL - 2*_CHARWIDTH(ORD(SEP_GUILLEMET));--| LARGEUR DE L'EMPLACEMENT POUR LA LIGNE DE MENU RAJOUTEE SUITE A LA MISE DU TITRE ACTUEL EN MENU	
      --
      --  OLDLENGTH:= AN8(ANOMOLDPROG)^;			--| LONGUEUR DE CE NOM ENCADRE DE GUILLEMETS	
      --  OFFSETOLDNOM:= ADR(ANOMOLDPROG) - ADR(MENU_PROGS^);		--| DECALAGE DU DEBUT DU MENUINFO AU NOM DE TITRE (LE MENUTITLE)	
      --  OFFSETDATA:= OFFSETOLDNOM + OLDLENGTH + 1;			--| DECALAGE AU ITEMS QUI SUIVENT LE TITRE	
      --  DELTA:= NEWLENGTH + 5;				--| DIFFERENCE DE TAILLE A L'AJOUT DU NOM ET DE SON OCTET DE LONGUEUR (L'ANCIEN NOM PASSE COMME ELEMENT DE MENU, AVEC 4 OCTETS DE PLUS)	
      --  OLDHMPROGSSIZE:= _GETHANDLESIZE(HDL(MENU_PROGS));			--| TAILLE PRESENTE DU MENUINFO	
      --  _SETHANDLESIZE(HDL(MENU_PROGS), OLDHMPROGSSIZE + DELTA);		--| ALLONGER LE MENUINFO	
      ----| DEPLACER LES ELEMENTS POSTERIEURS DU MENU	
      --  TDEPLACEE:= OLDHMPROGSSIZE - OFFSETDATA;			--| TAILLE DEPLACEE POUR LES ITEMS SUIVANTS	
      --  ASRC:= ADR(MENU_PROGS^) + OFFSETDATA; ADST:= ASRC + DELTA;		--| EMPLACEMENT DES DATAITEMS, ADRESSE DESTINATION UN PEU PLUS LOIN	
      --  IF (TDEPLACEE <> 0) THEN BEGIN
      --    _BLOCKMOVE(ASRC, ADST, OLDHMPROGSSIZE - OFFSETDATA);
      --  END;
      ----| PASSER LE TITRE DU MENU EN ITEM DE CELUI CI	
      --  ADST:= ADST-4; AS4(ADST)^:= 0;			--| RECULER DE 4 OCTETS ET METTRE 4 OCTETS NULS D'INDICATEURS	
      --  TDEPLACEE:= OLDLENGTH - 2;				--| ON VA RECOPIER LE NOM SANS LES GUILLEMETS NI L'OCTET DE LONGUEUR	 
      --  ADST:= ADST - TDEPLACEE;				--| RECULER DE LA LONGUEUR DU NOM QUI PASSE DANS LES ITEMS (IL PERD SE GUILLEMETS)		
      --  ASRC:= ADR(MENU_PROGS^) + OFFSETOLDNOM + 2;			--| ADRESSE DU DEBUT DE LA CHA"NE DU NOM HORS PREMIER GUILLEMET ET OCTET DE LONGUEUR	
      --  _BLOCKMOVE(ASRC, ADST, TDEPLACEE);
      --  DEC(ADST); AN8(ADST)^:= TDEPLACEE;			--| POINTER ET ECRIRE L'OCTET DE LONGUEUR DU NOUVEL ITEM	
      ----| METTRE LE NOUVEAU NOM EN TITRE DU MENU AVEC DES GUILLEMETS	
      --  DEC(ADST); AN8(ADST)^:= ORD(SEP_GUILLEMET);			--| GUILLEMET DE FIN	
      --  ADST:= ADST - NEWLENGTH;				--| RECULER LA DESTINATION DE LA TAILLE DU NOUVEAU NOM	
      --  ASRC:= ADR(@ATASK^.TASKJOB^.NOMPROGRAMME) + 1;			--| POINTER LE NOM SOURCE	
      --  _BLOCKMOVE(ASRC, ADST, NEWLENGTH);				--| DEPLACER LE NOM	
      --  DEC(ADST); AN8(ADST)^:= ORD(SEP_GUILLEMET); 			--| GUILLEMET DE DEBUT	
      --  DEC(ADST); AN8(ADST)^:= NEWLENGTH + 2;			--| LONGUEUR DU NOUVEAU NOM AVEC SES GUILLEMETS	
      ----| METTRE A JOUR LES DIMENSIONS DU MENU	
      --  DECLARE
      --    EM:	ENREGISTREMENTMENU	:= ENTETEDE( MENU_PROGS );
      --  BEGIN
      --    IF (WID > EM.LARGEUR) THEN EM.LARGEUR:= WID; END IF;			--| LE MENU A LA LARGEUR DE SON PLUS LARGE ELEMENT
      --    EM.HAUTEUR:= EM.HAUTEUR + MENU_LINE_HEIGHT;			--| AJOUTER UNE HAUTEUR DE TEXTE SYSTEME AU MENU TOTAL
      --  END;
      --  PROG_MENU_VERSION:= PROG_MENU_VERSION + 1;			--| INDIQUER QUE LE MENU PROGRAMME A CHANGE	
      --  PORTCOURANT( SAVE_PORT );				--| RESTAURER LE PORT	
         null;
      end;
      --|-------------------------------------------------------------------------------------------
      --|	PROCEDURE ENLEVE_DU_MENU_PROGS			
       procedure ENLEVE_DU_MENU_PROGS ( NOL :LINE_ID ) is
         -- TAILLEMENU	: NATURAL	:= MENU_PROGS.O.T'LENGTH;		--| TAILLE DE LA CHAINE DESCRIPTIVE DU MENU EN NB DE CARACTERES
         -- PERTETAILLE	: NATURAL;
      -- 
          -- PROCEDURE ENLEVELETITRE IS
            -- L_ANCIENTITRE	: NATURAL	:= CHARACTER'POS( MENU_PROGS.O.T(0) );		--| LONGUEUR DU TITRE DE MENU PROGRAMMES (NOM DU PROGRAMME EN COURS)
            -- IL	: NATURAL	:= L_ANCIENTITRE + 1;		--| INDICE DE LA LONGUEUR DE LA PREMIERE LIGNE DU MENU
            -- L_NOUVEAUTITRE	: NATURAL	:= CHARACTER'POS( MENU_PROGS.O.T(IL) );		--| LONGUEUR DU TITRE DE MENU PROGRAMMES (NOM DU PROGRAMME EN COURS)
      --      BEGIN NULL;
         -- --|	AMENER LE PREMIER ITEM EN TITRE	
            -- MENU_PROGS.O.T(0):= CHARACTER'VAL( L_NOUVEAUTITRE+2 );			--| L'OCTET DE LONGUEUR (L_NOUVEAUTITRE + DEUX GUILLEMETS)
            -- MENU_PROGS.O.T(1):= '"';				--| UN GUILLEMET DEVANT
            -- MENU_PROGS.O.T(1..L_NOUVEAUTITRE+1):= MENU_PROGS.O.T(IL+1..IL+L_NOUVEAUTITRE);	--| RECOPIER EN ARRIERE EN LAISSANT L'OCTET DE LONGUEUR ET LA PLACE D'UN GUILLEMET
            -- MENU_PROGS.O.T(L_NOUVEAUTITRE+2):= '"';			--| UN GUILLEMET DERRIERE
            -- IL:= L_NOUVEAUTITRE+3;
         -- --|	RAMENER LES ITEMS 2 ET SUIVANTS SUR LE PREMIER	
            -- PERTETAILLE:= L_ANCIENTITRE - 2 + 1 + 4;			--| ON A ENLEVE LE TITRE (SANS LES 2 GUILLEMETS) 4 OCTETS DE BANNIERES DE LA PREMIERE LIGNE PASSEE EN TITRE ET SON OCTET DE LONGUEUR	
            -- MENU_PROGS.O.T(IL+1-PERTETAILLE..TAILLEMENU-1-PERTETAILLE):= MENU_PROGS.O.T(IL+1..TAILLEMENU-1);
         -- END;
      -- --  
          -- PROCEDURE ENLEVELALIGNE IS
            -- L	: NATURAL	:= CHARACTER'POS( MENU_PROGS.O.T(0) );		--| LONGUEUR DU TITRE DE MENU PROGRAMMES (NOM DU PROGRAMME EN COURS)
            -- IL	: NATURAL	:= L + 1;			--| INDICE DE LA LONGUEUR DE LA PREMIERE LIGNE DU MENU
         -- BEGIN
            -- L:= CHARACTER'POS( MENU_PROGS.O.T(IL) );			--| LONGUEUR DE LA PREMIERE LIGNE DE MENU
            -- FOR N IN 1..NOL-1 LOOP				--| PASSER LES LIGNES PRECEDANT CELLE A RETIRER
               -- IL:= IL + L + 5; L:= CHARACTER'POS( MENU_PROGS.O.T(IL) );		--| AVANCER IL ET LIRE LA LONGUEUR
            -- END LOOP;
            -- IL:= IL + L + 5;				--| AVANCER IL SUR LA LONGUEUR DE LA LIGNE SUIVANT CELLE RETIREE
            -- PERTETAILLE:= L + 5;				--| NOMBRE D'OCTETS RETIRES AVEC LA LIGNE DE MENU
            -- MENU_PROGS.O.T(IL-PERTETAILLE..TAILLEMENU-1-PERTETAILLE):= MENU_PROGS.O.T(IL..TAILLEMENU-1);
         -- END;
      -- 
      begin null;
         -- IF (NOL = 0) THEN ENLEVELETITRE;			--| ON ARRETE LA TACHE D'AVANT PLAN MENTIONNEE DANS LE TITRE DU MENU PROGRAMME	
         -- ELSE ENLEVELALIGNE;				--| ON ARRETE UNE TACHE EN ARRIERE PLAN
         -- END IF;
         -- MISEAJOURLARGEURMENU;				--| MISE A JOUR DE LA LARGEUR DU MENU	
         -- DECLARE EM	: MENU_INFO	RENAMES MENU_PROGS.O.E;
         -- BEGIN EM.HEIGHT:= EM.HEIGHT - MENU_LINE_HEIGHT; END;		--| MISE A JOUR DE LA HAUTEUR DU MENU
         -- MENUTABLES.SETHANDLESIZE( MENUTABLES.HANDLE(MENU_PROGS), TAILLEMENU - PERTETAILLE );	--| MISE A JOUR DE LA TAILLE DE CHAINE DESCRIPTIVE DU MENU
         -- PROG_MENU_VERSION:= PROG_MENU_VERSION + 1;			--| INDIQUER QUE LE MENU PROGRAMME A CHANGE	
      end;

   
begin
  MENU_ID_HILITED := 0;
  NB_FLASHES      := 3;										--| INITIALISER LE MENU CHOISI, ET LE NOMBRE DE FLASHES	
  OPEN_PORT( MENUS_PORT );										--| METTRE EN PLACE ET OUVRIR LE PORT DUGESTIONNAIRE DES MENUS	
  MENU_PROGS  := NEW_MENU( GENRE_MENU_OBLIGE'POS( PROGS_MENU ), PROGS_STR );					--| ALLOUER LE PREMIER MENU OBLIGATOIRE : CELUI DE COMMUTATION PROGRAMMES	
  MENU_SYSTEM := NEW_MENU( GENRE_MENU_OBLIGE'POS( SYSTEM_MENU ), SYSTEM_STR );					--| ALLOUER LE SECOND MENU OBLIGATOIRE	
  APPEND_MENU( MENU_SYSTEM, SYSTEM_MENU_STR );								--| METTRE LA CHAINE INITIALE DU PREMIER ITEM (AU SUJET DU BUREAU)	
  PROG_MENU_VERSION := 0;										--| INITIALISER L'INDICATEUR DE CHANGEMENT DU MENU PROGRAMME	
  MENU_LIST := GET_MINIMAL_BAR;									--| UNE PETITE BARRE DE MENUS SYSTEME QUE L'ON POURRA COPIER	

  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_MENUS ) := MENUS_TOC'ADDRESS;					--| PORTER L'ADRESSE DE TOC MENUS DANS LA TABLE DES TOCS DU SYSTEME
  end if;

--======================================================================================================================
end	IMPL;
	----
