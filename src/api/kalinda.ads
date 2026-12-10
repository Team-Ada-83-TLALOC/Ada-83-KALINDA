--	1	2	3	4	5	6	7	8	9	10	11	12

with SYSTEM, CALENDAR, TYPES, MEMORY;

--======================================================================================================================





		package			KALINDA			is





--======================================================================================================================
										pragma PAGE;
--======================================================================================================================

			package		NOYAU			is

--======================================================================================================================

  use SYSTEM;

                    --  LOT 6T. LE MICRO-NOYAU D'ORIGINE (TACHES A PRIORITES, ENTREES, RENDEZ-VOUS) EST RETIRE : UN PROGRAMME EST
                    --  UNE TACHE ADA, LANCEE PAR SEGMENT_LOADER, ET UN SEUL PROGRAMME A LA FOIS APPELLE LE TOOLBOX. NOYAU DIT
                    --  LEQUEL ET OU SONT SES VARIABLES GLOBALES.
                    --  UNE "TACHE" (TSK) EST ICI UN PROGRAMME : LE BUREAU, OU UN PROGRAMME LANCE. ELLE A SES GLOBALES DES SA
                    --  DECLARATION ; SES FENETRES SONT A ELLE ; LES TACHES ADA QU'UN PROGRAMME DECLARE N'ONT PAS DE TSK : QUAND
                    --  ELLES APPELLENT LE TOOLBOX, C'EST AU NOM DE LEUR PROGRAMME, AVEC SES GLOBALES ET SES FENETRES.
                    --  SE SERVIR D'UNE TACHE QUI A ETE RENDUE EST UNE ERREUR DU SYSTEME, SIGNALEE PAR NO_TSK_GIVEN.

  type TSK			is private;							--| UN PROGRAMME VU DU TOOLBOX : LE BUREAU OU UN
  NO_TSK				: constant TSK;							--| PROGRAMME LANCE ; NO_TSK : AUCUN

                    --  DEMARRAGE

  procedure GO			( CODE, GLOBS :ADDRESS );						--| DECLARE LA TACHE DU BUREAU AVEC SES GLOBALES, LA
												--| REND COURANTE ET APPELLE CODE (UNE PROCEDURE SANS
												--| PARAMETRE) ; REVIENT QUAND CODE REVIENT. UN SECOND
												--| GO NE FAIT RIEN. GLOBS NULLE : NO_TSK_GIVEN

                    --  LES TACHES

  function  DECLARE_TSK		( GLOBS :ADDRESS )					return TSK;	--| UNE TACHE POUR UN PROGRAMME, AVEC L'ADRESSE DE
												--| SES GLOBALES ; NO_TSK SI LA TABLE EST PLEINE (31
												--| TACHES, LE BUREAU COMPRIS) OU SI GLOBS EST NULLE
  procedure DISPOSE_TSK		( T :in out TSK );							--| REND LA TACHE, T REVIENT A NO_TSK (UNE TACHE
												--| NULLE OU DEJA RENDUE : RIEN N'EST RENDU). LA
												--| TACHE COURANTE : NO_TSK_GIVEN, ET T RESTE
  function  CUR_TSK									return TSK;	--| LA TACHE COURANTE : CELLE QUI APPELLE LE TOOLBOX ;
												--| NO_TSK AVANT GO
  procedure SET_CUR_TSK		( T :TSK );							--| T DEVIENT LA TACHE COURANTE (SYSTEME : RESERVEE
												--| AU JETON DU TOOLBOX). UNE TACHE NULLE OU RENDUE :
												--| NO_TSK_GIVEN

                    --  LES VARIABLES GLOBALES D'UNE TACHE

  function  GADR			( T :TSK )					return ADDRESS;	--| L'ADRESSE DES GLOBALES D'UNE TACHE ; POUR NO_TSK,
												--| CELLES DU SYSTEME (LES APPELS FAITS AVANT GO).
												--| UNE TACHE RENDUE : NO_TSK_GIVEN

  NO_TSK_GIVEN			: exception;							--| UNE TACHE NULLE OU RENDUE LA OU IL EN FAUT UNE EN
												--| SERVICE ; LA TACHE COURANTE DONNEE A DISPOSE_TSK

------------------------------------------------------------------------------------------------------------------------

										pragma PAGE;
private
--......................................................................................................................

--				NOYAU		PRIVATE

--......................................................................................................................

  MAX_TSK				: constant NATURAL		:= 31;					--| NOMBRE MAXIMAL DE TACHES (LE BUREAU ET LES
												--| PROGRAMMES LANCES)
  type TSK			is new NATURAL range 0..MAX_TSK;					--| REFERENCE POUR UNE TACHE
  subtype TSK_IDX			is TSK range TSK'FIRST+1..TSK'LAST;
  NO_TSK				: constant TSK		:= 0;

--======================================================================================================================
end				NOYAU;						pragma PAGE;
--======================================================================================================================

			package		DEVICES			is

--======================================================================================================================

  use SYSTEM, TYPES, MEMORY;

  type PERIPHERAL			is private;							--| TOUT TYPE DE PERIPHERIQUE
  NO_PERIPHERAL			: constant PERIPHERAL;						--| ABSENCE DE PERIPHERIQUE

  type DRIVER			is private;							--| PILOTE D'UN OU PLUSIEURS PERIPHERIQUES
  NO_DRIVER			: constant DRIVER;							--| ABSENCE DE PILOTE

                    --  LOT 6S. LES REGLES DU PAQUETAGE :
                    --  - AUCUNE ROUTINE NE LEVE D'EXCEPTION, SAUF INPUT ET OUTPUT (IO_EXCEPTIONS.DEVICE_ERROR) : UN PILOTE OU UN
                    --    PERIPHERIQUE NUL, OU QUI A ETE RENDU, NE FAIT RIEN ET DONNE UN RESULTAT NUL ;
                    --  - UNE ROUTINE QU'UN PILOTE N'A PAS (ADRESSE NULLE DANS SON EN-TETE) N'EST PAS APPELEE ; SAUF CELLE
                    --    D'OUVERTURE, AUCUNE N'EST APPELEE TANT QUE LE PILOTE N'EST PAS OUVERT.

  type DRVR_FLAG			is ( CHARGE, OPEN, IN_RAM, ACTIF );					--| CARACTERES DU DRIVER. CHARGE : LA FICHE EST EN
												--| SERVICE (TENU PAR DEVICES) ; OPEN : POSE PAR LA
												--| ROUTINE D'OUVERTURE DU PILOTE, OTE PAR CELLE DE
												--| FERMETURE ; IN_RAM, ACTIF : SANS EMPLOI
  type DRVR_FLAGS			is array ( DRVR_FLAG ) of BOOLEAN;					--| MASQUE DES CARACTERES D'UN DRIVER

                    --  PARCOURS DES PILOTES (ILS SONT CHAINES. UN PILOTE PEUT GERER PLUSIEURS PERIPHERIQUES)

  function  FIRST_DRIVER								return DRIVER;	--| LE DERNIER OUVERT ; NO_DRIVER S'IL N'Y EN A PAS
  function  NEXT_DRIVER		( OF_DRIVER: DRIVER)				return DRIVER;	--| NO_DRIVER APRES LE DERNIER

                    --  OUVERTURE/FERMETURE DES PILOTES

  procedure OPEN_DRIVER		( THE_DRIVER :out DRIVER; ID :SHORT );					--| LE PILOTE DE LA RESSOURCE 'DRVR' ID ; DEJA OUVERT,
												--| IL EST RENDU TEL QUEL. NO_DRIVER : RESSOURCE
												--| ABSENTE, TABLE PLEINE (16 PILOTES), OU ROUTINE
												--| D'OUVERTURE QUI LEVE UNE EXCEPTION
  procedure CLOSE_DRIVER		( THE_DRIVER :in out DRIVER);						--| SES PERIPHERIQUES SONT RENDUS (LEURS NUMEROS NE
												--| DESIGNENT PLUS RIEN), LA VARIABLE REVIENT A
												--| NO_DRIVER. DEVICES NE SAIT PAS SI UN VOLUME MONTE
												--| SE SERT DU PILOTE : A L'APPELANT D'Y VEILLER
  procedure OPEN_ALL_DRIVERS;										--| LOT 6S : OUVRE TOUS LES PILOTES DES RESSOURCES
												--| 'DRVR' (LE BUREAU L'APPELLE A SON DEMARRAGE) ;
												--| CEUX QUI SONT OUVERTS LE RESTENT

                    --  CONTROLE/ETAT SUR LES PILOTES

  procedure CONTROL_DRIVER		( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS );				--| RIEN SI LE PILOTE N'A PAS DE ROUTINE DE CONTROLE
  procedure STATUS_DRIVER		( P :PERIPHERAL; STAT :ADDRESS );					--| DE MEME : CE QUE DESIGNE STAT N'EST PAS TOUCHE
  function  GET_FLAGS		( OF_DRIVER :DRIVER )				return DRVR_FLAGS;
  procedure SET_FLAGS		( OF_DRIVER :DRIVER; FLAGS :DRVR_FLAGS );				--| CHARGE N'EST PAS CHANGE

                    --  PARCOURS DES PERIPHERIQUES

  function  NEW_PERIPHERAL		( FOR_DRIVER :DRIVER )				return PERIPHERAL;	--| NO_PERIPHERAL : TABLE PLEINE (32 PERIPHERIQUES)
  function  FIRST_PERIPHERAL		( OF_DRIVER :DRIVER )				return PERIPHERAL;	--| LE DERNIER CREE PAR CE PILOTE
  function  NEXT_PERIPHERAL		( TO :PERIPHERAL )					return PERIPHERAL;	--| LE SUIVANT DU MEME PILOTE
  procedure SET_NAME		( P :PERIPHERAL; NAME :STRING);					--| 31 CARACTERES AU PLUS, LE RESTE EST COUPE
  procedure GET_NAME		( P :PERIPHERAL; NAME :in out STRING; LEN :out NATURAL );			--| LE NOM AU DEBUT DE NAME, LEN CARACTERES
  function  GET_SPECIFICS		( OF_PERIPHERAL :PERIPHERAL )				return ADDRESS;	--| NULL_ADDRESS POUR UN PERIPHERIQUE NEUF
  procedure SET_SPECIFICS		( OF_PERIPHERAL :PERIPHERAL; SPECIFICS :ADDRESS );

                    --  LECTURE/ECRITURE AUX PERIPHERIQUES : POS EST UN NUMERO DE BLOC DU PERIPHERIQUE, A PARTIR DE 1 ; LE PILOTE
                    --  RECOIT LA TAILLE DE BLOC EN OCTETS. IO_EXCEPTIONS.DEVICE_ERROR SI LE PERIPHERIQUE N'A PAS DE PILOTE OUVERT
                    --  OU SI CE PILOTE N'A PAS LA ROUTINE ; UNE EXCEPTION DU PILOTE SORT TELLE QUELLE

  generic
    type BLOC is private;
  function  INPUT			( P :PERIPHERAL; POS :POSITIVE )			return BLOC;

  generic
    type BLOC is private;
  procedure OUTPUT			( P :PERIPHERAL; POS :POSITIVE; B :BLOC );

  TOO_MANY_DRIVERS			: constant EXCEPTION_CODE		:= -29;				--| unitTblFullErr. LOT 6S : CES QUATRE NOMS ETAIENT
  TOO_MANY_PERIPHERALS		: constant EXCEPTION_CODE		:= -26;				--| dInstErr       DES VARIABLES SANS VALEUR ; CE SONT
  NO_SUCH_DRIVER			: constant EXCEPTION_CODE		:= -21;				--| badUnitErr     LES CODES D'INSIDE MACINTOSH, GARDES
  NOT_OPEN			: constant EXCEPTION_CODE		:= -28;				--| notOpenErr     POUR MEMOIRE (AUCUNE ROUTINE NE LES REND)

  type DRVR_CAP			is ( READ, WRITE, CTRL, STATE,					--| PROPRIETES DU DRIVER MENTIONNEES DANS SON ENTETE
				     FINALISE, PERIODIC, MOVE, RUN_PARALLEL );
  type DRVR_CAPS			is array( DRVR_CAP ) of BOOLEAN;

  type DRIVER_HEADER		is record
				  DO_OPEN		: ADDRESS;
				  DO_CLOSE	: ADDRESS;
				  DO_READ		: ADDRESS;
				  DO_WRITE	: ADDRESS;
				  DO_CONTROL	: ADDRESS;
				  DO_STATUS	: ADDRESS;
				  CAN		: DRVR_CAPS;	
				  NAME		: STRING( 1..32 );
				end record;

  package DRVRS			is new MEMORY.TABLES( DRIVER_HEADER, UBYTE, NATURAL );

------------------------------------------------------------------------------------------------------------------------
										pragma PAGE;
private
--......................................................................................................................

--				DEVICES		PRIVATE

--......................................................................................................................

  type DRIVER			is new UBYTE range 0..16;
  NO_DRIVER			: constant DRIVER			:= 0;
  subtype DRIVER_IDX		is DRIVER range 1..DRIVER'LAST;

  type PERIPHERAL			is new UBYTE range 0..32;		for PERIPHERAL'SIZE use 8;
  NO_PERIPHERAL			: constant PERIPHERAL		:= 0;
  subtype PERIPHERAL_IDX		is PERIPHERAL range 1..PERIPHERAL'LAST;


  type DRIVER_ENTRY			is record
				  RES_ID		: SHORT		:= -1;				--| IDENTIFICATEUR DE LA RESSOURCE DRVR DU PILOTE
				  NEXT		: DRIVER		:= NO_DRIVER;			--| LISTE DES DRIVERS DU SYSTEME POUR LE PARCOURS
				  CODE		: DRVRS.HDL	:= null;				--| BLOC CODE DU DRIVER DE PERIPHERAL(S) PROPREMENT DIT	
				  EST		: DRVR_FLAGS;					--| CARACTERES DU DRIVER (CHARGE, OUVERT, ENRAM, ACTIF)
				  CAN		: DRVR_CAPS;					--| PROPRIETES DU DRIVER (LIRE, ECRIRE, REPONDREAUCONTROLE, DONNERSONETAT, FINALISER, REVENIRPERIODIQUEMENT, BOUGER, TOURNERSANSTACHE)	
				  PERIPHERALS	: PERIPHERAL;					--| LISTE DES PERIPHERALS GERES PAR LE DRIVER
				end record;

  type DRVR_TABLE			is array( DRIVER_IDX'FIRST..DRIVER_IDX'LAST ) of DRIVER_ENTRY;

  type PERIPH_NAME			is record								--| TYPE CHAINE COMPACTE (STYLE PASCAL) POUR ASSURER 32 OCTETS D'ENCOMBREMENT
				  LEN		: UBYTE;
				  S		: STRING( 1 .. 31 );
				end record;		pragma PACK( PERIPH_NAME );
						for PERIPH_NAME'SIZE use 32*SYSTEM.STORAGE_UNIT;

  type PERIPH_REC			is record
				  CONTROLLER	: DRIVER		:= NO_DRIVER;
				  NEXT		: PERIPHERAL	:= NO_PERIPHERAL;
				  NAME		: PERIPH_NAME	:= (0,(others=>' '));		--| CHAINE TYPE PASCAL DE 31 CARACTERES
				  SPECIFICS	: ADDRESS;					--| TOUTE INFORMATION SPECIFIQUE POUR LE PILOTE
				end record;
  type PERIPH_TABLE			is array( PERIPHERAL_IDX'FIRST..PERIPHERAL_IDX'LAST ) of PERIPH_REC;

--======================================================================================================================
end				DEVICES;						pragma PAGE;
--======================================================================================================================

			package		DRAW			is

--======================================================================================================================

  use SYSTEM, TYPES, MEMORY;

  SCREEN_HEIGHT			:constant SHORT := 768;
  SCREEN_WIDTH			:constant SHORT := 1024;

  type POINT			is record H, V :SHORT; end record;					--| ORDRE H V POUR UNE MACHINE LITTLE ENDIAN (I386) LA JUXTAPOSITION DONNE UN ENTIER 32 BITS

  type RECT			is record TOP_LEFT, BOT_RIGHT :POINT ; end record;			--| TYPE DU RECTANGLE

  package RGNS			is new MEMORY.TABLES( RECT, SHORT, POSITIVE_SHORT );			--| RGN_B_BOX :RECT PUIS TABLE DES VHHM : ARRAY OF SHORT INDICES PAR POSITIVE_SHORT
  subtype RGN_HDL			is RGNS.HDL;							--| RENOMMAGE PAR COMMODITE
  function "="			( R1, R2 :RGN_HDL )			return BOOLEAN	renames RGNS."=";	--| PAREIL
  END_MARK			: constant SHORT	:= -32768;					--| SERT A TERMINER LES LIGNES DE REGIONS ET LES REGIONS

  type BITS_PLANE			is array( SHORT range <>, SHORT range <> ) of BOOLEAN;			--| TYPE POUR LA MATRICE DE BITS
									pragma PACk( BITS_PLANE );
  type BIT_MAP			is record
				  BASE_ADDR	: ADDRESS;					--| ON EVITE BEAUCOUP DE PROBLEMES AINSI (PROBLEMES LIES AUX ACCES ADA EN CONTEXTE SYSTEME)
				  ROW_BYTES	: SHORT;						--| NOMBRE D'OCTETS PAR LIGNE
				  BOUNDS		: RECT;						--| COORDONNEES DU RECTANGLE ENGLOBANT DEFINISSANT LES COORDONNEES DES PIXELS
				end record;

  N				: BOOLEAN renames TRUE;						--| NOIR (ENCRE) RENOMMAGE POUR FACILITER L ECRITURE DES DONNEES D'ICONE OU DE PATTERN
  O				: BOOLEAN renames FALSE;						--| VIDE PAS D ENCRE

  subtype PATTERN			is BITS_PLANE( 0..7, 0..7 );
  
  PAT_BLACK			: constant PATTERN	:= ( others=>(others=> N) );
  PAT_WHITE			: constant PATTERN	:= ( others=>(others=> O) );
  PAT_GRAY			: constant PATTERN	:= (						--| MOTIF GRIS POUR LE FOND D ECRAN
							( N,O,N,O,N,O,N,O ),
							( O,N,O,N,O,N,O,N ),
							( N,O,N,O,N,O,N,O ),
							( O,N,O,N,O,N,O,N ),
							( N,O,N,O,N,O,N,O ),
							( O,N,O,N,O,N,O,N ),
							( N,O,N,O,N,O,N,O ),
							( O,N,O,N,O,N,O,N )		);
  PAT_LTGRAY			: constant PATTERN	:= (						--| MOTIF GRIS POUR LES CONTOURS DE TIRAGE ET RETAILLE
 							( N,O,O,O,N,O,O,O ),
							( O,O,N,O,O,O,N,O ),
							( N,O,O,O,N,O,O,O ),
							( O,O,N,O,O,O,N,O ),
							( N,O,O,O,N,O,O,O ),
							( O,O,N,O,O,O,N,O ),
							( N,O,O,O,N,O,O,O ),
							( O,O,N,O,O,O,N,O )		);
		
  package PATTERNS			is new MEMORY.HANDLES( PATTERN );					--| POUR LES MOTIFS EN MEMOIRE
  subtype PAT_HDL			is PATTERNS.HDL;							--| RENOMMAGE COMMODE
  
  type CURSOR_REC			is record								--| TYPE DU CURSEUR
				  DATA		: BITS_PLANE ( 0..15, 0..15 );			--| LE DESSIN DU CURSEUR EN N ET B
				  MASK		: BITS_PLANE ( 0..15, 0..15 );			--| LES POINTS (BIT=1) OÙ L'ON TRACE EFFECTIVEMENT LE DESSIN DU CURSEUR
				  HOT_SPOT	: POINT;						--| LE POINT DE REFERENCE DU CURSEUR SUR LE PLAN DE BITS CURSEUR (POINT SOURIS)
				end record;

  package CURSORS			is new MEMORY.HANDLES ( CURSOR_REC );					--| POUR LES CURSEURS EN MEMOIRE
  subtype CURS_HDL			is CURSORS.HDL;							--| RENOMMAGE COMMODE

  type STYLE_ITEM			is ( BOLD, ITALIC, UNDERLINE, OUTLINE, SHADOW, CONDENSE, EXTEND, OVERLINE );	--| MODIFICATIONS DE STYLE POUR LES CARACTERES
  type STYLE			is array ( STYLE_ITEM ) of BOOLEAN;		pragma PACK( STYLE );
									for STYLE'SIZE use CHAR'SIZE;	--| SUPERPOSITION DE MODIFICATIONS DE STYLE, FORCER SUR UN OCTET

  type TRANSFER_MODE		is ( SRC_COPY, SRC_OR, SRC_XOR, SRC_BIC,				--| MODES DE TRANSFERT DE BITMAP
				 NOT_SRC_COPY, NOT_SRC_OR, NOT_SRC_XOR, NOT_SRC_BIC );
 
  type PEN_STATE			is record								--| ETAT DE PLUME
				  PN_LOC	: POINT;							--| LIEU DE LA POINTE
				  PN_SIZE	: POINT;							--| TAILLE DE LA PLUME
				  PN_MODE	: TRANSFER_MODE;						--| MODE DE TRANSFERT DU MOTIF
				  PN_PAT	: PATTERN;						--| MOTIF DE PLUME
				end record;
 
  package POLYGONS			is new MEMORY.TABLES ( RECT, POINT, SHORT );				--| POLY_B_BOX : RECT ENGLOBANT  SUIVI DE POLY_POINTS : ARRAY OF POINTS INDICES EN SHORT
  subtype POLY_HDL			is POLYGONS.HDL;							--| RENOMMAGE COMMODE

  package PICTURES			is new MEMORY.TABLES ( SHORT, SHORT, SHORT );				--| SIZE : SHORT SUIVI DU CONTENU : ARRAY OF SHORT
  subtype PIC_HDL			is PICTURES.HDL;							--| RENOMMAGE COMMODE

  type POINT_2D			is new LONG;							--| ASSOCIATION DES COORDONNEES H ET V DANS L'ORDRE HV (LITTLE ENDIAN) OU VH (BIG ENDIAN) POUR LE TRI DES POINTS
  package COLLECTEURS		is new MEMORY.TABLES ( SHORT, POINT_2D, POSITIVE_SHORT );			--| OPERATIONS SUR LES TABLES COLLECTRICES DE POINTS (ENTETE = DERNIER INDICE OCCUPE)
  subtype COLLECTEUR		is COLLECTEURS.HDL;							--| RENOMMAGE PAR COMMODITE
										pragma PAGE;
  type GRAF_REC			is record								--| LE TYPE DU PPORT GRAPHIQUE OU ENVIRONNEMENT DE DESSIN
				  DEVICE		: SHORT;						--| TYPE DE SUPPORT DE TRACE
				  PORT_BITS	: BIT_MAP;					--| BITMAP DE TRACE
				  PORT_RECT	: RECT;						--| RECTANGLE ENGLOBANT DU PPORT
				  VIS_RGN		: RGN_HDL;					--| REGION DE VISIBILITE
				  CLIP_RGN	: RGN_HDL;					--| REGION DE DECOUPE
				  BK_PAT		: PATTERN;					--| MOTIF DE FOND
				  FILL_PAT	: PATTERN;					--| MOTIF DE REMPLISSAGE DE FIGURE
				  PN_STATE	: PEN_STATE;					--| ETAT DE LA PLUME
				  PN_VIS		: SHORT;						--| NIVEAU DE VISIBILITE DE LA PLUME
				  TX_FONT		: SHORT;						--| POLICE EN EFFET
				  TX_FACE		: STYLE;						--| MODIFICATEUR DE STYLE
				  TX_MODE		: TRANSFER_MODE;					--| MODE DE TRANSFERT TEXTE
				  TX_SIZE		: SHORT;						--| TAILLE DE CARACTERE
				  SP_EXTRA	: FIXED;						--| NOMBRE MOYEN DE PIXELS ELARGISSANT LE BLANC (JUSTIFICATION)
				  PAT_STRETCH	: SHORT;						--|
				  PIC_SAVE	: PIC_HDL;					--| IMAGE ATTACHEE EVENTUELLE
				  RGN_SAVE	: COLLECTEUR;					--| COLLECTEUR DE POINTS REGION EN FABRICATION
				  POLY_SAVE	: POLY_HDL;					--| POLYGONE EN FABRICATION
				end record;

  package GRAF_PORTS		is new MEMORY.HANDLES ( GRAF_REC );					--| POIGNEES DE PORT GRAPHIQUE
  subtype GRAF_PORT			is GRAF_PORTS.HDL;							--| RENOMMAGE COMMODE
  function  "="			( G1, G2 :GRAF_PORT )				return BOOLEAN
				renames GRAF_PORTS."=";						--| PAREIL
  
  type FONT_INFO			is record								--| PARAMETRES DE POLICE
				  ASCENT, DESCENT,							--| HAMPE ET JAMBAGE
				  WID_MAX, LEADING	: SHORT;						--| LARGEUR MAX ET RECOUVREMENT
				end record;

		--  GRAFPORT ROUTINES
 
  procedure OPEN_PORT		( PORT :in out GRAF_PORT );						--| ALLOCATION ET INITIALISATION D UN PORT GRAPHIQUE
  procedure INIT_PORT		( PORT :in out GRAF_PORT );						--| REINITIALISATION DE PORT (PAS DE REALLOC VIS_RGN ET CLIP_RGN)
  procedure CLOSE_PORT		( PORT :in out GRAF_PORT );						--| FERMETURE DE PORT (VIS_RGN ET CLIP_RGN DETRUITES) RESTE UN DISPOS A FAIRE
  procedure SET_PORT		( PORT :GRAF_PORT );						--| POSITIONNE LE PORT COURANT
  function  GET_PORT								return GRAF_PORT;	--| RETOURNE LE PORT COURANT
  procedure GRAF_DEVICE		( DEVICE :SHORT );							--| RETOURNE LE SUPPORT DE TRACE
  procedure SET_PORT_BITS		( BM :BIT_MAP );							--| SPECIFIE LE PLAN DE BITS A TRACER
  procedure PORT_SIZE		( WIDTH_HEIGHT :POINT );						--| RETAILLE DU PORT_RECT (PAS DE CHANGEMENT VISIBLE)
  procedure MOVE_PORT_TO		( TOP_LEFT_GLOBAL :POINT );						--| REPOSITIONNE LE PORT_RECT
  procedure SET_ORIGIN		( ORIG :POINT );							--| CHANGE LE POINT ORIGINE DU PORT (LIEU PORT DU COIN ECRAN REEL)
  procedure SET_CLIP		( RGN :RGN_HDL );							--| AFFECTE LA REGION DE DECOUPE
  procedure GET_CLIP		( RGN :in out RGN_HDL );						--| RETOURNE LA DECOUPE
  procedure CLIP_RECT		( R :RECT );							--| AFFECTE UNE DECOUPE RECTANGULAIRE
  procedure BACK_PAT		( PAT :PATTERN );							--| AFFECTE UN MOTIF DE FOND

		--  CURSOR HANDLING ROUTINES

  procedure INIT_CURSOR;										--| INITIALISATION DU CURSEUR (FLECHE NIVEAU 0)
  procedure SET_CURSOR		( CRSR :CURSOR_REC );						--| AFFECTE LE CURSEUR
  procedure HIDE_CURSOR;										--| DESCEND LE CURSEUR (INVISIBLE SOUS NIVEAU 0)
  procedure SHOW_CURSOR;										--| REMONTE LE CURSEUR (VISIBLE AU NIVEAU 0)
  procedure OBSCURE_CURSOR;										--| EFFACE TEMPORAIREMENT LE CURSEUR (REAPPARAIT AU BOUGE SOURIS)
  procedure HIDE_CURSOR_IN		( R :RECT );							--| LOT 6R : DESCEND LE CURSEUR COMME HIDE_CURSOR, MAIS NE L'EFFACE TOUT DE SUITE QUE S'IL TOUCHE R (COORDONNEES D'ECRAN) ; SINON IL RESTE VISIBLE JUSQU'AU PREMIER MOUVEMENT DE LA SOURIS (SHIELD_CURSOR)

		--  PEN AND LINE DRAWING ROUTINES

  procedure HIDE_PEN;										--| DESCEND LE NIVEAU PLUME (INVISIBLE SOUS PN_VIS 0)
  procedure SHOW_PEN;										--| REMONTE LE NIVEAU PLUME (VISIBLE A PN_VIS 0)
  procedure GET_PEN			( PT :out POINT );							--| LIEU DE LA PLUME
  function  GET_PEN_STATE								return PEN_STATE;	--| LIT L ETAT DE LA PLUME
  procedure SET_PEN_STATE		( PN_STATE :PEN_STATE );						--| AFFECTE UN ETAT DE PLUME
  procedure PEN_SIZE		( WIDTH, HEIGHT :SHORT );						--| AFFECTE UNE TAILLE DE PLUME
  procedure PEN_MODE		( MODE :TRANSFER_MODE );						--| AFFECTE UN MODE DE TRACE
  procedure PEN_PAT			( PAT :PATTERN );							--| AFFECTE UN MOTIF DE TRACE
  procedure PEN_NORMAL;										--| TAILLE (1,1) SRC_COPY NOIR
  procedure MOVE_TO			( P :POINT );							--| REPOSITIONNE LA PLUME SANS TRACER
  procedure MOVE			( DH, DV :SHORT );							--| DEPLACE LA PLUME SANS TRACER
  procedure LINE_TO			( P :POINT );							--| TRACE UNE LIGNE JUSQU AU POINT
  procedure LINE			( DH, DV :SHORT );							--| TRACE UNE LIGNE SUR LA DISTANCE

		--  TEXT DRAWING ROUTINES

  procedure TEXT_FONT		( FONT :SHORT );							--| AFFECTE UNE POLICE
  procedure TEXT_FACE		( FACE :STYLE );							--| AFFECTE UN STYLE
  procedure TEXT_MODE		( MODE :TRANSFER_MODE );						--| AFFECTE UN MODE DE TRANSFERT
  procedure TEXT_SIZE		( SIZE :SHORT );							--| AFFECTE UNE TAILLE
  procedure SPACE_EXTRA		( EXTRA :FIXED );							--| AFFECTE LE NOMBRE MOYEN DE PIXELS ELARGISSANT LE BLANC EN JUSTIFICATION
  procedure DRAW_CHAR		( CH :CHAR );							--| TRACE UN CARACTERE
  procedure DRAW_STRING		( S :STRING );							--| TRACE UNE CHAINE DE CARACTERES
  procedure DRAW_TEXT		( TEXT_BUF :ADDRESS; FIRST_BYTE :NATURAL;
				  BYTE_COUNT :POSITIVE );						--| TRACE UN TEXTE EN TAMPON
  function  CHAR_WIDTH		( CH :CHAR )					return SHORT;	--| DONNE LA LARGEUR D UN CARACTERE
  function  STRING_WIDTH		( S :STRING )					return SHORT;	--| DONNE LA LARGEUR D UNE CHAINE
  function  TEXT_WIDTH		( TEXT_BUF :ADDRESS; FIRST_BYTE :NATURAL;
				  BYTE_COUNT :POSITIVE )				return SHORT;	--| DONNE LA LARGEUR D UN TEXTE EN TAMPON
  function  GET_FONT_INFO								return FONT_INFO;	--| RETOURNE L INFORMATION DE POLICE CARACTERE

		--  CALCULATIONS WITH RECTANGLES

  procedure OFFSET_RECT		( R :in out RECT; DH_DV :POINT );					--| TRANSLATE UN RECTANGLE
  procedure INSET_RECT		( R :in out RECT; DH_DV :POINT );					--| CONTRACTION/DILATATION D UN RECTANGLE
  function  SECT_RECT		( RECT1, RECT2 :RECT )				return RECT;	--| RECTANGLE INTERSECTION
  function  UNION_RECT		( RECT1, RECT2 :RECT )				return RECT;	--| ENGLOBANT REUNION
  function  PT_IN_RECT		( PT :POINT; R :RECT )				return BOOLEAN;	--| VRAI SI PIXEL EN BAS/DROITE DE PT EST DANS RECT
  procedure PT_2_RECT		( PT1, PT2 :POINT; DST_RECT :out RECT );				--| RECTANGLE ENGLOBANT DEUX POINTS
  procedure PT_TO_ANGLE		( R :RECT; PT :POINT; ANGLE :out SHORT );				--| ANGLE ENTIER EN DEGRES ENTRE LA VERTICALE ET LA LIGNE CENTRE RECT AU PT
  function  EMPTY_RECT		( R :RECT )					return BOOLEAN;	--| VRAI SI RECTANGLE VIDE
  function  EQUAL_RECT		( RECT1, RECT2 :RECT )				return BOOLEAN;	--| LOT 6I : VRAI SI LES QUATRE COTES SONT LES MEMES (DEUX RECTANGLES VIDES DE COTES DIFFERENTS NE SONT PAS EGAUX)

		--  GRAPHIC OPERATIONS ON RECTANGLES

  procedure FRAME_RECT		( R :RECT );							--| CADRE INTERIEUR AU RECT AVEC LARGEUR/HAUTEUR DE PLUME
  procedure PAINT_RECT		( R :RECT );							--| REMPLISSAGE AVEC FILL_PAT ET MODE
  procedure ERASE_RECT		( R :RECT );							--| REMPLISSAGE EN SRC_COPY ET BK_PAT
  procedure INVERT_RECT		( R :RECT );							--| INVERSION N ET B DU RECT
  procedure FILL_RECT		( R :RECT; PAT :PATTERN );						--| REMPLISSAGE EN SRC_COPY ET PAT

		--  GRAPHIC OPERATIONS ON OVALS

  procedure FRAME_OVAL		( R :RECT );
  procedure PAINT_OVAL		( R :RECT );
  procedure ERASE_OVAL		( R :RECT );
  procedure INVERT_OVAL		( R :RECT );
  procedure FILL_OVAL		( R :RECT; PAT :PATTERN );

		--  GRAPHIC OPERATIONS ON ROUNDED-CORNER RECTANGLES

  procedure FRAME_ROUND_RECT		( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );
  procedure PAINT_ROUND_RECT		( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );
  procedure ERASE_ROUND_RECT		( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );
  procedure INVERT_ROUND_RECT		( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );
  procedure FILL_ROUND_RECT		( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT; PAT :PATTERN );

		--  GRAPHIC OPERATIONS ON ARCS AND WEDGES

  procedure FRAME_ARC		( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );
  procedure PAINT_ARC		( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );
  procedure ERASE_ARC		( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );
  procedure INVERT_ARC		( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );
  procedure FILL_ARC		( R :RECT; START_ANGLE, ARC_ANGLE :SHORT; PAT :PATTERN );

		--  CALCULATIONS WITH REGIONS

  function  NEW_RGN									return RGN_HDL;	--| ALLOCATION D UNE REGION
  procedure OPEN_RGN;										--| DEBUT D ACCUMULATION EN REGION
  procedure CLOSE_RGN		( DST_RGN :in out RGN_HDL );						--| FIN D ACCUMULATION
  procedure DISPOSE_RGN		( RGN :in out RGN_HDL );						--| DESTRUCTION LIBERATION DE REGION
  procedure COPY_RGN		( SRC_RGN :RGN_HDL; DST_RGN :in out RGN_HDL );				--| COPIE DE REGION
  procedure SET_EMPTY_RGN		( RGN :in out RGN_HDL );						--| MISE A REGION VIDE
  procedure RECT_RGN		( RGN :in out RGN_HDL; R :RECT );					--| MISE A REGION RECTANGLE
  procedure OFFSET_RGN		( RGN :in out RGN_HDL; DH_DV :POINT );					--| TRANSLATION DE REGION
  procedure INSET_RGN		( RGN :in out RGN_HDL; DH_DV :POINT );					--| CONTRACTION/DILATATION DE REGION
  procedure SECT_RGN		( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );			--| REGION INTERSECTION
  procedure UNION_RGN		( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );			--| REGION REUNION
  procedure DIFF_RGN		( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );			--| REGION DIFFERENCE
  procedure XOR_RGN			( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );			--| REGION UNE OU L AUTRE PAS LES DEUX (XOR)
  function  PT_IN_RGN		( PT :POINT; RGN :RGN_HDL )				return BOOLEAN;	--| VRAI SI PT DANS RGN
  function  RECT_IN_RGN		( R :RECT; RGN :RGN_HDL )				return BOOLEAN;	--| VRAI SI UN PIXEL DU RECT EST DANS LA RGN
  function  EQUAL_RGN		( RGN_A, RGN_B :RGN_HDL )				return BOOLEAN;	--| VRAI SI REGIONS A DEFINITIONS IDENTIQUES
  function  EMPTY_RGN		( RGN :RGN_HDL )					return BOOLEAN;	--| VRAI SI REGION VIDE

		--  GRAPHIC OPERATIONS ON REGIONS

  procedure FRAME_RGN		( RGN :RGN_HDL );
  procedure PAINT_RGN		( RGN :RGN_HDL );
  procedure ERASE_RGN		( RGN :RGN_HDL );
  procedure INVERT_RGN		( RGN :RGN_HDL );
  procedure FILL_RGN		( RGN :RGN_HDL; PAT :PATTERN );

		--  BIT TRANSFER OPERATIONS

  procedure SCROLL_RECT		( R :RECT; DH, DV :SHORT; UPDATE_RGN :RGN_HDL );				--| GLISSEMENT DANS L INTERSECTION VIS CLIP PORT_RECT BOUNDS
  procedure COPY_BITS		( SRC_BITS :BIT_MAP; DST_BITS :in out BIT_MAP;
				  SRC_RECT, DST_RECT :RECT;						--| COPIE DE BITS ENTRE PLANS, MISE A L ECHELLE, MASQUAGE DESTINATION
				  MODE :TRANSFER_MODE; MASK :RGN_HDL);
  procedure COPY_MASK		( SRC_BITS, MSK_BITS :BIT_MAP; DST_BITS :in out BIT_MAP;
                                          SRC_RECT, MSK_RECT, DST_RECT :RECT );					--| LA SOURCE, LA OU LE MASQUE VAUT 1 ; MISE A L'ECHELLE ET DECOUPE DE COPY_BITS
		  

		--  CALCULATIONS WITH POLYGONS

  function  OPEN_POLY								return POLY_HDL;	--| DEBUT DE COLLECTE POLYGONE
  procedure CLOSE_POLY;										--| FIN DE COLLECTE POLYGONE
  procedure KILL_POLY		( POLY :in out POLY_HDL );						--| DESTRUCTION DE POLYGONE
  procedure OFFSET_POLY		( POLY :in out POLY_HDL; DH, DV :SHORT );				--| TRANSLATION DE POLYGONE

		--  GRAPHIC OPERATIONS ON POLYGONS

  procedure FRAME_POLY		( POLY :POLY_HDL );							--| CADRE EN TRACE DE PLUME SUR LE CONTOUR (DEPASSE EN BAS ET A DROITE)
  procedure PAINT_POLY		( POLY :POLY_HDL );							--| REMPLISSAGE INTERNE AU CONTOUR
  procedure ERASE_POLY		( POLY :POLY_HDL );
  procedure INVERT_POLY		( POLY :POLY_HDL );
  procedure FILL_POLY		( POLY :POLY_HDL; PAT :PATTERN );

		--  CALCULATIONS WITH POINTS

  function  "+"			( A, B :POINT )					return POINT;
  function  "-"			( A, B :POINT )					return POINT;
  function  "-"			( A :POINT )					return POINT;
  function  LOCAL_TO_GLOBAL		( PT :POINT )					return POINT;	--| PASSAGE AUX COORDONNEES PORT_BITS.BOUNDS.TOP_LEFT = (0,0)
  function  GLOBAL_TO_LOCAL		( PT :POINT )					return POINT;

		--  MISCELLANEOUS ROUTINES

  function  RANDOM									return SHORT;	--| ENTIER UNIFORMEMENT DISTRIBUE
  procedure SET_RAND_SEED		( SEED :LONG );							--| LOT 6I : POSE LA GRAINE DE RANDOM DU PROGRAMME (randSeed ; 1 AU LANCEMENT), RAMENEE DANS 1 .. 2**31 - 2
  function  GET_RAND_SEED								return LONG;	--| LOT 6I : LA GRAINE COURANTE : LA REPOSER REDONNE LA MEME SUITE
  function  GET_PIXEL		( H, V :SHORT )					return BOOLEAN;	--| LECTURE D UN PIXEL
  procedure STUFF_HEX		( THING_PTR : PTR; S :STRING );					--| STOCKAGE EN PTR D UNE CHAINE  EN CHIFFRES HEXA
  procedure SCALE_PT		( PT :in out POINT; SRC_RECT, DST_RECT :RECT );				--| MISE A L ECHELLE LARGEUR HAUTEUR (H V) SUIVANT PROPORTIONS RECTANGLES
  procedure MAP_PT			( PT :in out POINT; SRC_RECT, DST_RECT :RECT );				--| POSITION DILATEE DE PT DANS SRC SUIVANT PROPORTIONS
  procedure MAP_RECT		( R :in out RECT; SRC_RECT, DST_RECT :RECT );				--| POSITION ECHELLE SUIVANT PROPORTIONS
  procedure MAP_RGN			( RGN :in out RGN_HDL; SRC_RECT, DST_RECT :RECT );			--| REPOSITION DE REGION SUIVANT PROPORTIONS
  procedure MAP_POLY		( POLY :in out POLY_HDL; SRC_RECT, DST_RECT :RECT );			--| REPOSITION DE POLYGONE SUIVANT PROPORTIONS

--======================================================================================================================
end				DRAW;						pragma PAGE;
--======================================================================================================================

			package		FONTS			is

--======================================================================================================================

  use  TYPES, DRAW;

  type STANDARD_FONT		is ( SYSTEM_FONT,							--| LE CHICAGO 12
	    			     APPL_FONT, NEWYORK, GENEVA, MONACO, TIMES, COURIER );

  type FONT_TYPE			is ( PROPORTIONNELLE, LARGEURFIXE, TABLELARGEURSSEULE );
  type O_W			is record
				  OFFSET	: SBYTE;
				  WIDTH	: SBYTE;
				end record;
  type O_W_T			is array (CHAR range <>) of O_W;
  type LOC_T			is array (CHAR range <>) of SHORT;

  type FONT_REC ( FIRST_CHAR, LAST_CHAR :CHAR; COL, F_RECT_HEIGHT :SHORT )
				is record
				  FNT_TYPE	: FONT_TYPE;
				  WID_MAX		: SHORT;
				  KERN_MAX	: SHORT;
				  F_RECT_WIDTH	: SHORT;
				  ASCENT		: SHORT;
				  DESCENT		: SHORT;
				  LEADING		: SHORT;
				  BIT_IMAGE	: DRAW.BITS_PLANE ( 1..F_RECT_HEIGHT, 1..COL );
				  LOC_TABLE	: LOC_T ( FIRST_CHAR..LAST_CHAR ); 
				  OW_TABLE	: O_W_T ( FIRST_CHAR..LAST_CHAR );
				end record;				pragma PACK( FONT_REC );

  type FONT_PTR			is access FONT_REC;
  type FONT_HDL			is access FONT_PTR;

  type FM_INPUT			is record
				  FAMILY		: SHORT;
				  SIZE		: SHORT;
				  FACE		: DRAW.STYLE;
				  NEED_BITS	: BOOLEAN;
				  DEVICE		: SHORT;
				  NUMER, DENOM	: POINT;
				end record;

  type FM_OUTPUT			is record
				  FNT_HDL		: FONT_HDL;
				  BOLD		: SBYTE;
				  ITALIC		: SBYTE;
				  UL_OFFSET	: SBYTE;
				  UL_SHADOW	: SBYTE;
				  UL_THICK	: SBYTE;
				  SHADOW		: SBYTE;
				  EXTRA		: SBYTE;
				  ASCENT		: SBYTE;
				  DESCENT		: SBYTE;
				  WID_MAX		: SBYTE;
				  LEADING		: SBYTE;
				  UNUSED		: SBYTE;
				  NUMER, DENOM	: POINT;
				end record;
  type FM_OUT_PTR			is access FM_OUTPUT;


		--  GETTING FONT INFORMATION

  procedure GET_FONT_NAME		( FONT_NUM :SHORT; THE_NAME :out STRING );				--| LOT 6L : LE NOM DE LA FAMILLE (Chicago, Geneva, New York, Monaco, Times, Courier, OU LE NOM DE SA RESSOURCE 'FONT' DE TAILLE 0), COMPLETE A BLANC OU COUPE ; A BLANC SI ELLE N'EN A PAS
  procedure GET_F_NUM		( FONT_NAME :STRING; THE_NUM :out SHORT );				--| LOT 6L : LE NUMERO DE LA FAMILLE DE CE NOM, SANS LA CASSE NI LES BLANCS DE FIN ; -1 SI AUCUNE
  function  REAL_FONT		( FONT_NUM :SHORT; SIZE :SHORT )			return BOOLEAN;	--| LOT 6L : VRAI SI LA TAILLE EXISTE, SANS SUBSTITUTION

		--  KEEPING FONTS IN MEMORY

  procedure SET_FONT_LOCK		( LOCK_FLAG :BOOLEAN );						--| LOT 6L : LA DERNIERE POLICE CHOISIE, SI ELLE VIENT D'UN FICHIER, NON PURGEABLE (OU PURGEABLE SI SA RESSOURCE L'EST)

		--  ADVANCED ROUTINES

  function  FM_SWAP_FONT		( IN_REC :FM_INPUT )				return FM_OUT_PTR;	--| LOT 6L : LA TAILLE EXACTE, SINON LA PLUS PROCHE DE LA FAMILLE, SINON GENEVA DE LA TAILLE LA PLUS PROCHE, SINON CHICAGO 12 ; LA POLICE RENDUE EST CHARGEE ET BIEN FORMEE

--======================================================================================================================
end				FONTS;						pragma PAGE;
--======================================================================================================================

			package		EVENTS			is

--======================================================================================================================

  use TYPES;

  type EVENT_TYPE 			is ( MOUSE_DOWN, MOUSE_UP, MOUSE_MOVE,					--| INTERACTION UTILISATEUR
				     KEY_DOWN, KEY_UP, AUTO_KEY, DISK_EVENT,
	  
 		 		     EN_ARRIERE_PLAN, EN_AVANT_PLAN, UPDATE_EVENT,			--| EVENEMENTS INTERNES
				     ACTIVATE_EVENT, START_EVENT, STOP_EVENT, OPEN_EVENT,
				     DYN_EVENT,
				     NULL_EVENT );
	  

  type EVENT_MASK			is private;
  EVERY_EVENT			: constant EVENT_MASK;
  NONE				: constant EVENT_MASK;						--| ENSEMBLE VIDE
  INTERACTIVES			: constant EVENT_MASK;						--| ENSEMBLE DES EVENEMENTS INTERACTIFS
  NON_INTERACTIVES			: constant EVENT_MASK;						--| ENSEMBLE DES EVENEMENTS NON INTERACTIFS (PEUVENT ETRE REÇUS PAR LES TACHES QUI NE SONT PAS EN INTERACTION AVEC L'UTILISATEUR)

  type MODIFIER			is ( CTRL, ALT, MAJUSCULE, ALPHA_LOCK, ALT_GR, NO6,NO7, ACTIVATION );
  type MODIFIERS			is array ( MODIFIER ) of BOOLEAN;		pragma PACK ( MODIFIERS );

  type EVENT_RECORD ( WHAT :EVENT_TYPE := NULL_EVENT ) is record
				  VALUE	: LONG;
				  MESSAGE	: MEMORY.HDL;
				  TIME	: CALENDAR.TIME;
				  WHERE	: DRAW.POINT;
				  MODIF	: MODIFIERS;						--| LOT 6M : LES TOUCHES AU MOMENT OU L'EVENEMENT EST POSTE ; ACTIVATION : DANS UN ACTIVATE_EVENT SEULEMENT
				end record;

  type KEY_MAP			is array (0..127) of BOOLEAN;


		--  ACCESSING EVENTS

  procedure GET_NEXT_EVENT		( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD );
  procedure EVENT_AVAIL		( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD );
  procedure WAIT_NEXT_EVENT	( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD;			--| LOT 5B (INSIDE MACINTOSH VI, WaitNextEvent) : ATTENDRE
				  SLEEP :DURATION; MOUSE_RGN :DRAW.RGN_HDL := null );			--| SANS TENIR LE JETON, AU PLUS SLEEP ; MOUSE_MOVE QUAND
											--| LA SOURIS EST HORS DE MOUSE_RGN

		--  READING THE MOUSE

  function  GET_MOUSE							return DRAW.POINT;		--| EN COORDONNEES GLOBALES (LE MACINTOSH REND DES COORDONNEES LOCALES AU PORT)
  function  BUTTON								return BOOLEAN;		--| LOT 6M : D'APRES LES MOUSE_DOWN ET MOUSE_UP POSTES
  function  STILL_DOWN							return BOOLEAN;		--| LOT 6M : BOUTON ENFONCE ET AUCUN MOUSE_DOWN NI MOUSE_UP EN ATTENTE
  function  WAIT_MOUSE_UP							return BOOLEAN;		--| LOT 6M : COMME STILL_DOWN ; SINON RETIRE LE MOUSE_UP EN ATTENTE

		--  READING THE KEYBOARD AND KEYPAD

  procedure GET_KEYS		( THE_KEYS :out KEY_MAP );						--| LOT 6M : LES TOUCHES TENUES, PAR LEUR CODE X11 (CELUI DE VALUE / 256)

		--  MISCELLANEOUS ROUTINES

  function  CLOCK								return CALENDAR.TIME;
  function  TICK_COUNT							return CALENDAR.TIME;
  function  GET_DBL_TIME							return DURATION;
  function  GET_CARET_TIME							return DURATION;

  function "+"			( T1, T2 :EVENT_TYPE )			return EVENT_MASK;
  function "+"			( M  :EVENT_MASK; T  :EVENT_TYPE )		return EVENT_MASK;
  function "-"			( M  :EVENT_MASK; T  :EVENT_TYPE )		return EVENT_MASK;
  function "-"			( M1 :EVENT_MASK; M2 :EVENT_MASK )		return EVENT_MASK;
  function "/"			( T  :EVENT_TYPE; M  :EVENT_MASK )		return BOOLEAN;		--| FONCTION APPARTENANCE

		--  OS EVENTS

  procedure POST_EVENT		( T :EVENT_TYPE; VAL :LONG; MESSAGE :MEMORY.HDL );			--| LOT 6M : SOURIS, CLAVIER, DISK_EVENT, DYN_EVENT ; FILE PLEINE : LE PLUS ANCIEN MOUSE_MOVE OU AUTO_KEY, SINON LE PLUS ANCIEN, EST PERDU
  procedure FLUSH_EVENTS		( FLUSH_MASK, STOP_MASK :EVENT_MASK );
  procedure GET_OS_EVENT		( M :EVENT_MASK; E :out EVENT_RECORD );
  procedure OS_EVENT_AVAIL		( M :EVENT_MASK; E :out EVENT_RECORD );
  procedure SET_EVENT_MASK		( M :EVENT_MASK );							--| LOT 6M : LE MASQUE DU PROGRAMME QUI APPELLE (SOURIS ET CLAVIER QUAND IL EST DEVANT)

------------------------------------------------------------------------------------------------------------------------
										pragma PAGE;
private
--......................................................................................................................

--				EVENTS		PRIVATE

--......................................................................................................................

  type EVENT_MASK			is array (EVENT_TYPE) of BOOLEAN;		pragma PACK ( EVENT_MASK );
  EVERY_EVENT			: constant EVENT_MASK	:= ( others => TRUE );
  NONE				: constant EVENT_MASK	:= ( others => FALSE );
  INTERACTIVES			: constant EVENT_MASK	:= ( MOUSE_DOWN..AUTO_KEY   => TRUE,
							     DISK_EVENT..NULL_EVENT => FALSE );
  NON_INTERACTIVES			: constant EVENT_MASK	:= ( MOUSE_DOWN..AUTO_KEY   => FALSE,
							     DISK_EVENT..NULL_EVENT => TRUE );

--======================================================================================================================
end				EVENTS;						pragma PAGE;
--======================================================================================================================

			package		TOOL_UTILS		is

--======================================================================================================================

  use  TYPES, MEMORY, DRAW;

  type INT_64_BIT			is record HI_LONG, LO_LONG	: LONG;
				end record;

  type PAT_ARRAY			is array ( SHORT range <> ) of PATTERN;
  type PAT_LIST ( NB_OF_PATS :SHORT )	is record
				  PATS	: PAT_ARRAY ( 1..NB_OF_PATS );
				end record;

  COTE_ICONE			: constant SHORT	:= 32;
  subtype ICON_PLANE		is BITS_PLANE ( 0..COTE_ICONE-1 , 0..COTE_ICONE-1 );
  type ICON			is record								--| L'ICONE EST CONSTITUEE DE CES DEUX ELEMENTS
				  D	: ICON_PLANE;
				  MSK	: ICON_PLANE;
				end record;
  package ICNS			is new MEMORY.HANDLES( ICON );					--| DEFINITION DES ICONES
  subtype ICON_HDL			is ICNS.HDL;
  function  "="			( ICN1, ICN2 :ICNS.HDL )				return BOOLEAN
    renames ICNS."=";

  ARROW_CURSOR_ID			: constant SHORT	:= 0;
  IBEAM_CURSOR_ID			: constant SHORT	:= 1;
  CROSS_CURSOR_ID			: constant SHORT	:= 2;
  PLUS_CURSOR_ID			: constant SHORT	:= 3;
  WATCH_CURSOR_ID			: constant SHORT	:= 4;

  FILE_ICON_ID			: constant SHORT	:= 0;
  APPL_ICON_ID			: constant SHORT	:= -1;
  DISK_ICON_ID			: constant SHORT	:= -2;
  TRASH_ICON_ID			: constant SHORT	:= -3;
  FOLDER_ICON_ID			: constant SHORT	:= -4;
  ALERT_ICON_ID			: constant SHORT	:= -5;
  CAUTION_ICON_ID			: constant SHORT	:= -6;
  NOTE_ICON_ID			: constant SHORT	:= -7;
  TRASH_FULL_ICON_ID		: constant SHORT	:= -8;									--| LOT 5H : LA CORBEILLE PLEINE

  package STRS			is new MEMORY.TABLES( NATURAL, CHAR, POSITIVE );
  subtype STRING_HDL		is STRS.HDL;
  function  "="			(STR1, STR2 :STRING_HDL)				return BOOLEAN
    renames STRS."=";

                    --  LOT 6R. LES REGLES DU PAQUETAGE (INSIDE MACINTOSH I-465, "THE TOOLBOX UTILITIES") :
                    --  - LES BITS SONT NUMEROTES COMME DANS TAHX : LE BIT N EST LE BIT N mod 8 DE L'OCTET D'ADRESSE
                    --    BYTE_PTR + N / 8, LE BIT 0 D'UN OCTET ETANT SON BIT DE POIDS FAIBLE (LE 68000 COMPTE DANS L'AUTRE SENS) ;
                    --  - UNE CHAINE VIDE N'A PAS DE POIGNEE : NEW_STRING REND UNE POIGNEE NULLE ;
                    --  - UNE POIGNEE NULLE, UNE RESSOURCE ABSENTE, UN INDICE HORS D'UNE LISTE, UN NUMERO DE BIT OU UNE
                    --    TAILLE NEGATIFS NE FONT RIEN.

                    --  FIXED POINT ARITHMETIC

  function FIX_RATIO		( NUMER, DENOM :SHORT )				return FIXED;	--| NUMER / DENOM, ARRONDI AU PLUS PRES (LA DEMIE
												--| S'ELOIGNE DE ZERO) ; DENOM = 0 : LE PLUS GRAND
												--| FIXE, DU SIGNE DE NUMER
  function FIX_MUL			( A, B :FIXED )					return FIXED;	--| A * B, ARRONDI DE MEME, BORNE A 16#7FFFFFFF#
												--| ET A -2**31
  function FIX_ROUND		( X :FIXED )					return SHORT;	--| L'ENTIER LE PLUS PROCHE, LA DEMIE VERS LE HAUT
												--| (4,5 : 5 ; -3,5 : -3), BORNE A 32767

                    --  STRING MANIPULATION

  function  NEW_STRING		( THE_STRING :STRING )				return STRING_HDL;	--| UNE POIGNEE NEUVE ; NULLE POUR UNE CHAINE VIDE
  procedure SET_STRING		( H :in out STRING_HDL; THE_STRING :STRING );				--| LA CHAINE DE H DEVIENT THE_STRING ; H NULLE EST
												--| CREEE, SAUF POUR UNE CHAINE VIDE (ELLE RESTE
												--| NULLE) ; H NON NULLE EST GARDEE
  function  GET_STRING		( STRING_ID :SHORT )				return STRING_HDL;	--| LA RESSOURCE 'STR ' ; NULLE SI ELLE MANQUE
  procedure GET_IND_STRING		( STR_LIST_ID :SHORT; INDEX :SHORT; THE_STR :in out STR255 );		--| LA CHAINE INDEX (A PARTIR DE 1) DE LA LISTE
												--| 'STR#' ; VIDE SI LA LISTE MANQUE OU SI
												--| L'INDICE EN SORT

                    --  BYTE MANIPULATION

  function  MUNGER			( STR :STRING_HDL; START_POS :POSITIVE;					--| CHERCHE, REMPLACE, INSERE OU SUPPRIME DANS LA
                                          STR1 :STRING; S1 :POSITIVE; L1 :INTEGER;				--| CHAINE DE STR A PARTIR DE LA POSITION START_POS
                                          STR2 :STRING; S2 :POSITIVE; L2 :NATURAL )		return NATURAL;	--| (LA PREMIERE EST 1). UNE CHAINE VIDE TIENT LIEU
												--| DU POINTEUR NUL DU MACINTOSH.
												--| AVEC UNE CIBLE, STR1( S1 .. S1 + L1 - 1 ) (STR1
												--| NON VIDE ET L1 > 0) : ELLE EST CHERCHEE ;
												--| ABSENTE, MUNGER REND 0. STR2 VIDE : SIMPLE
												--| RECHERCHE, MUNGER REND SA PLACE. SINON ELLE EST
												--| REMPLACEE PAR STR2( S2 .. S2 + L2 - 1 ) (L2 =
												--| 0 : SUPPRIMEE).
												--| SANS CIBLE : LA SECTION DE L1 CARACTERES A
												--| PARTIR DE START_POS (L1 < 0 : JUSQU'A LA FIN ;
												--| L1 = 0 : INSERTION) EST REMPLACEE DE MEME.
												--| MUNGER REND LA POSITION QUI SUIT LE
												--| REMPLACEMENT ; 0, SANS RIEN FAIRE, POUR UNE
												--| POIGNEE NULLE, START_POS AU-DELA DE LA FIN PLUS
												--| UN, UNE TRANCHE QUI SORT DE SA CHAINE
  procedure PACK_BITS		( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT );			--| COMPACTE SRC_BYTES OCTETS (PackBits) ; AU PIRE
												--| N + ( N + 127 ) / 128 OCTETS ECRITS ; LES DEUX
												--| POINTEURS SONT AVANCES
  procedure UNPACK_BITS		( SRC_PTR, DST_PTR :in out PTR; DST_BYTES :SHORT );			--| REND DST_BYTES OCTETS (LA TAILLE DECOMPACTEE)
												--| D'UNE SUITE COMPACTEE ; LES DEUX POINTEURS
												--| SONT AVANCES

                    --  BIT MANIPULATION

  function  BIT_TST			( BYTE_PTR :PTR; BIT_NUM :LONG )			return BOOLEAN;	--| LE BIT BIT_NUM EST-IL A 1 ? (NEGATIF : FAUX)
  procedure BIT_SET			( BYTE_PTR :PTR; BIT_NUM :LONG );					--| LE MET A 1
  procedure BIT_CLR			( BYTE_PTR :PTR; BIT_NUM :LONG );					--| LE MET A 0

                    --  LOGICAL OPERATIONS

  function  BIT_AND			( VALUE1, VALUE2 :LONG )				return LONG;	--| SUR LES 32 BITS DES VALEURS
  function  BIT_OR			( VALUE1, VALUE2 :LONG )				return LONG;
  function  BIT_XOR			( VALUE1, VALUE2 :LONG )				return LONG;
  function  BIT_NOT			( VALUE :LONG )					return LONG;
  function  BIT_SHIFT		( VALUE :LONG; COUNT :SHORT )				return LONG;	--| VERS LES POIDS FORTS SI COUNT > 0, FAIBLES SI
												--| COUNT < 0, DE abs COUNT mod 32 POSITIONS ; DES
												--| ZEROS ENTRENT

                    --  OTHER OPERATIONS ON LONG INTEGERS

  function  HI_WORD			( X :LONG )					return SHORT;	--| LES 16 BITS DE POIDS FORT DE LA VALEUR
  function  LO_WORD			( X :LONG )					return SHORT;	--| SES 16 BITS DE POIDS FAIBLE
  procedure LONG_MUL		( A, B :LONG; DEST :out INT_64_BIT );					--| LE PRODUIT SUR 64 BITS : HI_LONG LES 32 BITS DE
												--| POIDS FORT (ET LE SIGNE), LO_LONG LES AUTRES

                    --  GRAPHIC UTILITIES

  procedure SCREEN_RES		( SCRN_H_RES, SCRN_V_RES :out SHORT );					--| LES POINTS PAR POUCE DE L'ECRAN (72)
  function  GET_ICON		( ICON_ID :SHORT )					return ICON_HDL;	--| LA RESSOURCE 'ICON' ; NULLE SI ELLE MANQUE
  procedure PLOT_ICON		( THE_RECT :RECT; THE_ICON :ICON_HDL );					--| L'ICONE DANS LE RECTANGLE DU PORT COURANT, LA
												--| OU SON MASQUE VAUT 1 ; NULLE : RIEN
  function  GET_PATTERN		( PAT_ID :SHORT )					return PAT_HDL;	--| LA RESSOURCE 'PAT ' ; NULLE SI ELLE MANQUE
  procedure GET_IND_PATTERN		( THE_PATTERN :out PATTERN; PAT_LIST_ID :SHORT; INDEX :SHORT );		--| LE MOTIF INDEX (A PARTIR DE 1) DE LA LISTE
												--| 'PAT#' ; BLANC SI LA LISTE MANQUE OU SI
												--| L'INDICE EN SORT
  function  GET_CURSOR		( CURSOR_ID :SHORT )				return CURS_HDL;	--| LA RESSOURCE 'CURS' ; NULLE SI ELLE MANQUE
  procedure SHIELD_CURSOR		( SHIELD_RECT :RECT; OFFSET_PT :POINT );				--| LE CURSEUR DESCEND D'UN NIVEAU (SHOW_CURSOR LE
												--| REMONTE) ; IL EST EFFACE S'IL TOUCHE LE
												--| RECTANGLE, SINON AU PREMIER MOUVEMENT DE LA
												--| SOURIS. OFFSET_PT EST RETRANCHE DU RECTANGLE :
												--| ( 0, 0 ) S'IL EST EN COORDONNEES D'ECRAN, LE
												--| COIN DE PORT_BITS.BOUNDS S'IL EST EN
												--| COORDONNEES DU PORT
  function  GET_PICTURE		( PIC_ID :SHORT )					return PIC_HDL;	--| LA RESSOURCE 'PICT' ; NULLE SI ELLE MANQUE

                    --  MISCELLANEOUS UTILITIES

  function  DELTA_POINT		( PTA, PTB :POINT )					return LONG;	--| PTA - PTB : LA DIFFERENCE DES V EN POIDS FORT,
												--| CELLE DES H EN POIDS FAIBLE (16 BITS CHACUNE)
  function  SLOPE_FROM_ANGLE		( ANGLE :SHORT )					return FIXED;	--| LA PENTE DH / DV D'UNE DROITE D'ANGLE DONNE
												--| (DEGRES, 0 EN HAUT, 90 A DROITE, MODULO 180 ;
												--| V VERS LE BAS : 45 DONNE -1) ; 90 : LE PLUS
												--| PETIT FIXE
  function  ANGLE_FROM_SLOPE		( SLOPE :FIXED )					return SHORT;	--| L'ANGLE, DE 1 A 180, AU DEGRE LE PLUS PROCHE ;
												--| UNE PENTE NULLE REND 180


  PAT_BLACK_NUM			: constant SHORT	:= 1;
  PAT_DK_GRAY_NUM			: constant SHORT	:= 2;
  PAT_GRAY_NUM			: constant SHORT	:= 3;
  PAT_LT_GRAY_NUM			: constant SHORT	:= 4;
  PAT_WHITE_NUM			: constant SHORT	:= 5;

--======================================================================================================================
end				TOOL_UTILS;					pragma PAGE;
--======================================================================================================================

			package		WINDOWS			is

--======================================================================================================================

  use  SYSTEM, TYPES, MEMORY, DRAW, EVENTS, TOOL_UTILS;

  type WINDOW			is private;
  NO_WINDOW			: constant WINDOW;

  type GENRE_MESSAGE		is ( OP_INIT, OP_DRAW, OP_HIT, OP_CALC, OP_GROW, OP_FINAL );		--| MESSAGES POUR LA WINDOW DEFINITION FUNCTION
  type OFFSETS			is array( GENRE_MESSAGE )  of INT;					--| TYPE POUR LA TABLE DE DECALAGES DE L'ADRESSE DU WDEF_REC START A L'ENTREE DE PROCEDURE
  package WDEFS			is new MEMORY.TABLES( OFFSETS, UBYTE, SBYTES );				--| DEFINITIONS FOR WDEF.HANDLES AND RES_HANDLES

  DOCUMENT			: constant SHORT	:= 0;						--| VARIANTES DE FENETRES A PASSER DANS LE PROC_ID
  ALERT_FRAME			: constant SHORT	:= 1;
  SIMPLE_FRAME			: constant SHORT	:= 2;
  SHADED_FRAME			: constant SHORT	:= 3;
  DOCUMENT_NO_GROW			: constant SHORT	:= 4;
  ROUND_CORNER : constant SHORT := 16;									--| LOT 6N : 16 A 23, COINS RONDS (DIAMETRES 16, 4, 6, 8, 10, 12, 20, 24)

  DIALOG_KIND			: constant SBYTE	:= 127;						--| POUR LE WINDOW_REC.KIND QUAND ON A UNE FENETRE DIALOGUE

  MBAR_HEIGHT			: constant SHORT	:= 20;
  SCROLLER_WIDTH			: constant SHORT	:= 16;
  DRAG_BAR_HEIGHT			: constant SHORT	:= 19;

  type WIN_ZONE			is ( WHOLE, IN_DESK, IN_CONTENT, IN_DRAG, IN_GROW,
				     IN_CLOSE, IN_MENU, IN_SYS_WIN );					--| VALEURS POUR FIND_WINDOW

  type CONSTRAINT			is ( NO_CONSTRAINT, H_AXIS_ONLY, V_AXIS_ONLY );


		--  INITIALIZATION AND ALLOCATION

  function  GET_W_MGR_PORT								return GRAF_PORT;
  function NEW_WINDOW ( BOUNDS_RECT :RECT; TITLE :STRING; VISIBLE :BOOLEAN:= TRUE;				--| BEHIND NO_WINDOW : DEVANT ; LE PORT DE LA FENETRE DEVIENT COURANT
 				  PROC_ID :SHORT:= 0; BEHIND :WINDOW:= NO_WINDOW;
 				  GO_AWAY_FLAG :BOOLEAN:= TRUE; REF_CON :MEMORY.HDL:= null )return WINDOW;
  function GET_NEW_WINDOW ( WINDOW_ID :SHORT; BEHIND :WINDOW ) return WINDOW;					--| PAS FAIT (PAS DE RESSOURCE 'WIND') : REND NO_WINDOW
  procedure CLOSE_WINDOW ( THE_WINDOW :in out WINDOW );							--| LOT 6N : RETIREE ET RENDUE, SAUF SA FICHE ; DISPOSE_WINDOW ENSUITE
  procedure DISPOSE_WINDOW		( THE_WINDOW :in out WINDOW );

		--  WINDOW_DISPLAY

  procedure SET_W_TITLE		( THE_WINDOW :WINDOW; TITLE :STRING );
  procedure GET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :out STRING );						--| LOT 6N : COMPLETE A BLANC OU COUPE
  procedure SELECT_WINDOW		( THE_WINDOW :WINDOW );
  procedure HIDE_WINDOW		( THE_WINDOW :WINDOW );
  procedure SHOW_WINDOW		( THE_WINDOW :WINDOW );
  procedure SHOW_HIDE ( THE_WINDOW :WINDOW; SHOW_FLAG :BOOLEAN );						--| SANS ALLUMAGE NI ACTIVATION
  procedure HILITE_WINDOW		( THE_WINDOW :WINDOW; F_HILITE :BOOLEAN );
  function  HILITED			( THE_WINDOW :WINDOW )				return BOOLEAN;	--| POUR DIALOGS ENTRE AUTRES
  procedure BRING_TO_FRONT ( THE_WINDOW :WINDOW );							--| LOT 6N : L'ORDRE SEUL (SELECT_WINDOW ALLUME ET ACTIVE)
  procedure SEND_BEHIND ( THE_WINDOW, BEHIND_WINDOW :WINDOW );						--| LOT 6N : BEHIND_WINDOW NO_WINDOW : AU FOND
  function FRONT_WINDOW return WINDOW;									--| LOT 6N : LA PREMIERE FENETRE VISIBLE DU PROGRAMME (UNE FENETRE CACHEE EST IGNOREE PARTOUT)
  procedure DRAW_GROW_ICON		( THE_WINDOW :WINDOW );

		--  MOUSE LOCATION

  procedure FIND_WINDOW		( THE_PT :POINT; WHICH_WINDOW :out WINDOW; PART :out WIN_ZONE );
  function  TRACK_GO_AWAY		( THE_WINDOW :WINDOW; THE_PT :POINT )			return BOOLEAN;

		--  WINDOW MOVEMENT AND SIZING

  procedure MOVE_WINDOW		( THE_WINDOW :WINDOW; PT_GLOBAL :POINT; FRONT :BOOLEAN );
  procedure DRAG_WINDOW		( THE_WINDOW :WINDOW; START_PT :POINT; BOUNDS_RECT :RECT );
  function GROW_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT ) return POINT;			--| LA TAILLE (H, V), MEME INCHANGEE (INSIDE MACINTOSH : 0) ; SIZE_RECT : (MINIMUM, MAXIMUM)
  procedure SIZE_WINDOW ( THE_WINDOW :WINDOW; WIDTH_HEIGHT :POINT; F_UPDATE :BOOLEAN );				--| LOT 6N : F_UPDATE FAUX, LA MISE A JOUR N'EST PAS AUGMENTEE

		--  UPDATE REGION MAINTENANCE

  procedure INVAL_RECT		( BAD_RECT :RECT );
  procedure INVAL_RGN		( BAD_RGN :RGN_HDL );
  procedure VALID_RECT		( GOOD_RECT :RECT );
  procedure VALID_RGN		( GOOD_RGN :RGN_HDL );
  procedure BEGIN_UPDATE		( THE_WINDOW :WINDOW );
  procedure END_UPDATE		( THE_WINDOW :WINDOW );

		--  MISCELLANEOUS ROUTINES

  function  PORT_OF			( THE_WINDOW :WINDOW )				return GRAF_PORT;	--| POUR CONTROLS ENTRE AUTRES
  function  NEXT_OF			( THE_WINDOW :WINDOW )				return WINDOW;
  procedure SET_W_REF_CON		( THE_WINDOW :WINDOW; DATA :MEMORY.HDL );
  function  GET_W_REF_CON		( THE_WINDOW :WINDOW )				return MEMORY.HDL;
  procedure SET_WINDOW_PIC		( THE_WINDOW :WINDOW; PIC : PIC_HDL );
  function  GET_WINDOW_PIC		( THE_WINDOW :WINDOW )				return PIC_HDL;
  function  PIN_RECT		( R :RECT; PT :POINT )				return POINT;
  function  DRAG_GRAY_RGN		( THE_RGN :RGN_HDL; START_PT :POINT;
				  LIMIT_RECT, SLOP_RECT :RECT;
 				  AXIS :CONSTRAINT; ACTION_PROC :ADDRESS )		return POINT;
  procedure SET_CONTROL_LIST_OF	( THE_WINDOW :WINDOW; DATA :MEMORY.HDL );
  function  CONTROL_LIST_OF		( THE_WINDOW :WINDOW )				return MEMORY.HDL;

		--  LOW LEVEL ROUTINES

  procedure CHECK_UPDATE		( THE_EVENT :out EVENT_RECORD );
  procedure CLIP_ABOVE		( THE_WINDOW :WINDOW );
  procedure SAVE_OLD		( THE_WINDOW :WINDOW );
  procedure DRAW_NEW		( THE_WINDOW :WINDOW; UPDATE :BOOLEAN );
  procedure PAINT_ONE		( THE_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL );
  procedure PAINT_BEHIND		( START_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL );
  procedure CALC_VIS		( THE_WINDOW :WINDOW );
  procedure CALC_VIS_BEHIND		( START_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL );

  procedure INTERACTIVE_TSK_WINS_IN_FRONT;								--| RAMENE DANS L'ORDRE AU PREMIER PLAN LES FENETRES D'UNE TACHE INTERACTIVE
  procedure SET_W_KIND		( THE_WINDOW :WINDOW; KIND :SBYTE );					--| POUR DIALOGS
  function  GET_W_KIND		( THE_WINDOW :WINDOW )			return SBYTE;		--| POUR DIALOGS
  function  VISIBLE			( THE_WINDOW :WINDOW )			return BOOLEAN;		--| POUR DIALOGS
  function  GET_W_STRUC_RGN		( THE_WINDOW :WINDOW )			return RGN_HDL;		--| POUR DIALOGS

  NULL_WINDOW, NO_SUCH_WINDOW		: EXCEPTION_CODE;

------------------------------------------------------------------------------------------------------------------------
										pragma PAGE;
private
--......................................................................................................................

--				WINDOWS		PRIVATE

--......................................................................................................................

  type WINDOW_REC			is record
				  PORT		: DRAW.GRAF_PORT;
				  KIND		: SBYTE;
				  VAR_CODE	: SBYTE;						--| LES 4 BITS BAS DU PROC_ID
				  VISIBLE		: BOOLEAN;
				  HILITED		: BOOLEAN;
				  GO_AWAY_FLAG	: BOOLEAN;
				  SPARE_FLAG	: BOOLEAN;
				  STRUC_RGN	: RGN_HDL;
				  CONT_RGN	: RGN_HDL;
				  UPDATE_RGN	: RGN_HDL;
				  DEF_PROC	: WDEFS.HDL;
				  DATA_HDL	: HDL;
				  TITLE		: STRING_HDL;
				  TITLE_WIDTH	: SHORT;
				  CONTROL_LIST	: MEMORY.HDL;
				  WINDOW_PIC	: PICTURES.HDL;
				  REF_CON		: MEMORY.HDL;
				  OWNER		: NOYAU.TSK;
				end record;

  package WINS			is new MEMORY.HANDLES ( WINDOW_REC );
  type WINDOW			is new WINS.HDL;

  NO_WINDOW			: constant WINDOW	:= null;

--======================================================================================================================
end				WINDOWS;						pragma PAGE;
--======================================================================================================================

			package		CONTROLS			is

--======================================================================================================================

  use  SYSTEM, TYPES, MEMORY, DRAW, WINDOWS, TOOL_UTILS;

  type CONTROL			is private;
  NO_CONTROL			: constant CONTROL;							--| LOT 6O : LE CONTROLE NUL (CE QUE RENDENT
												--| DISPOSE_CONTROL ET FIND_CONTROL)

  type FAMILY_ID			is new SBYTE;
  type VARIANT			is ( CHECK_BOX,	PUSH_BUTTON,	RADIO_BUTTON, 	SCROLL_BAR );

  type ACTION			is ( OP_INIT, OP_FINAL, OP_DRAW, OP_TEST, OP_CALC,			--| OPERATIONS FOURNIES PAR LA DEFINITION DE CONTROLE
				     OP_DRAG, OP_POSITION, OP_THUMB, OP_TRACK );
  type OFFSETS			is array( ACTION ) of INT;						--| DECALAGES AUX ROUTINES DE LA DEFINITION DU CONTROLE
  package CDEFS			is new MEMORY.TABLES( OFFSETS, UBYTE, NATURAL );				--| CODE DES ROUTINES PRECEDE D UN ENTETE CONTENANT LES DECALAGES

  type CONTROL_PART			is ( NOTHING,	INACTIVE,		WHOLE,	 	BUTTON_OR_BOX,
				     THUMB,	UP_ARROW,		DOWN_ARROW,
				     PAGE_UP,	PAGE_DOWN
				);

		--  INITIALIZATION AND ALLOCATION

  function  NEW_CONTROL		( THE_WINDOW :WINDOW; BOUNDS_RECT :RECT; TITLE :STRING;
				  PROC_ID :VARIANT; VISIBLE :BOOLEAN := TRUE;
 				  VALUE :SHORT := 0; MIN :SHORT := 0; MAX :SHORT:= 1;
                                          REF_CON :MEMORY.HDL := null )			return CONTROL;	--| EN TETE DE LA LISTE DE LA FENETRE, TRACE SI
												--| VISIBLE ; NO_WINDOW : NO_CONTROL
  function  GET_NEW_CONTROL		( CONTROL_ID :SHORT; THE_WINDOW :WINDOW )		return CONTROL;	--| PAS FAIT (PAS DE RESSOURCE 'CNTL') : NO_CONTROL
  procedure DISPOSE_CONTROL		( THE_CONTROL :in out CONTROL );					--| LOT 6O : CACHE, RETIRE DE LA LISTE ET RENDU ;
												--| L'ARGUMENT REVIENT A NO_CONTROL
  procedure KILL_CONTROLS		( OF_WINDOW :WINDOW );						--| TOUS LES CONTROLES DE LA FENETRE

		--  CONTROL DISPLAY

  procedure SET_C_TITLE		( THE_CONTROL :CONTROL; TITLE :STRING );				--| LOT 6O : LE CONTROLE EST RETRACE
  procedure GET_C_TITLE		( THE_CONTROL :CONTROL; TITLE :in out STR255 );				--| LEN ET LES LEN PREMIERS CARACTERES DE S
  procedure HIDE_CONTROL		( THE_CONTROL :CONTROL );						--| EFFACE, ET SA PLACE A METTRE A JOUR
  procedure SHOW_CONTROL		( THE_CONTROL :CONTROL );
  procedure DRAW_CONTROLS		( OF_WINDOW :WINDOW );						--| LES CONTROLES VISIBLES ; LE PREMIER CREE DEVANT
  procedure HILITE_CONTROL		( THE_CONTROL :CONTROL; PART :CONTROL_PART:= WHOLE );			--| NOTHING : ACTIF, SANS EXERGUE ; INACTIVE :
												--| GRISE ; SINON LA PARTIE EN EXERGUE
												--| (BUTTON_OR_BOX, UP_ARROW, DOWN_ARROW).
												--| LOT 6O : RIEN SI L'ETAT NE CHANGE PAS

		--  MOUSE LOCATION

  procedure FIND_CONTROL		( LOCAL_POINT :POINT; THE_WINDOW :WINDOW;				--| LE CONTROLE VISIBLE QUI CONTIENT LE POINT ET
                                          WHICH_CONTROL :out CONTROL; PART :out CONTROL_PART );			--| SA PARTIE, INACTIVE S'IL EST INACTIF ; SINON
												--| NO_CONTROL ET NOTHING (FENETRE CACHEE AUSSI)
  function  TRACK_CONTROL		( THE_CONTROL :CONTROL; START_PT :POINT;				--| LA PARTIE OU LE BOUTON DE LA SOURIS EST
 				  ACTION_PROC :ADDRESS:= NULL_ADDRESS )			return CONTROL_PART;
												--| RELACHE, SI C'EST CELLE DE START_PT ; SINON
												--| NOTHING. LOT 6O : NOTHING AUSSI POUR UN
												--| CONTROLE INACTIF OU CACHE
  function  TEST_CONTROL		( THE_CONTROL :CONTROL; LOCAL_POINT :POINT)		return CONTROL_PART;
												--| COMME FIND_CONTROL, POUR UN SEUL CONTROLE

		--  CONTROL MOVEMENT AND SIZING

  procedure MOVE_CONTROL		( THE_CONTROL :CONTROL; NEW_TOP_LEFT :POINT );
  procedure DRAG_CONTROL		( THE_CONTROL :CONTROL; START_PT :POINT;
				  LIMIT_RECT, SLOP_RECT :RECT; AXE :CONSTRAINT );
  procedure SIZE_CONTROL		( THE_CONTROL :CONTROL; WIDTH, HEIGHT :SHORT );

		--  CONTROL SETTING AND RANGE

  procedure SET_CTL_VALUE		( OF_CONTROL :CONTROL; TO :SHORT );
  function  GET_CTL_VALUE		( OF_CONTROL :CONTROL )				return SHORT;
  procedure SET_CTL_MIN		( OF_CONTROL :CONTROL; TO :SHORT );
  function  GET_CTL_MIN		( OF_CONTROL :CONTROL )				return SHORT;
  procedure SET_CTL_MAX		( OF_CONTROL :CONTROL; TO :SHORT );
  function  GET_CTL_MAX		( OF_CONTROL :CONTROL )				return SHORT;

		--  MISCELLANEOUS ROUTINES

  procedure SET_C_REF_CON		( THE_CONTROL :CONTROL; DATA :MEMORY.HDL );
  function  GET_C_REF_CON		( THE_CONTROL :CONTROL )				return MEMORY.HDL;
  procedure SET_CTL_ACTION		( THE_CONTROL :CONTROL; ACTION_PROC :ADDRESS );
  function  GET_CTL_ACTION		( THE_CONTROL :CONTROL )				return ADDRESS;
  procedure SET_CONTROL_LIST_OF	( THE_WINDOW :WINDOW; TO :CONTROL );
  function  CONTROL_LIST_OF		( THE_WINDOW :WINDOW )				return CONTROL;
  function  NEXT_OF			( THE_CONTROL :CONTROL )				return CONTROL;
  function  BOX_OF			( THE_CONTROL :CONTROL )				return RECT;
  function  WINDOW_OF		( THE_CONTROL :CONTROL )				return WINDOW;
 
		--  ACTION PROCEDURE FOR TRACK_CONTROL

  -- PROCEDURE MY_ACTION      ( THE_CONTROL :CONTROL; PART :CONTROL_PART );					--| LOT 6O : LE PROFIL QUE TRACK_CONTROL APPELLE,
												--| A 30 HZ TANT QUE LE BOUTON EST ENFONCE SUR LA
												--| PARTIE (PAS POUR LE CURSEUR). APPELEE PAR SON
												--| ADRESSE : DE NIVEAU BIBLIOTHEQUE

------------------------------------------------------------------------------------------------------------------------
										pragma PAGE;
private
--......................................................................................................................

--				CONTROLS		PRIVATE

--......................................................................................................................

  type CONTROL_REC			is record
				  FAMILY		: FAMILY_ID;
				  VAR_CODE	: VARIANT;
				  VISIBLE		: BOOLEAN;
				  HILITE		: CONTROL_PART;
				  OWNER		: WINDOW;
				  BOUNDS		: RECT;
				  DEF_PROC	: CDEFS.HDL;
				  DATA		: MEMORY.HDL;
				  ACTION		: ADDRESS;
				  REF_CON		: MEMORY.HDL;
				  VAL		: SHORT;
				  MIN		: SHORT;
				  MAX		: SHORT;
				  TITLE		: STRING_HDL;
				end record;

  package CTRLS			is new MEMORY.HANDLES ( CONTROL_REC );
  type CONTROL			is new CTRLS.HDL;
  NO_CONTROL			: constant CONTROL	:= null;

--======================================================================================================================
end				CONTROLS;						pragma PAGE;
--======================================================================================================================

			package		MENUS			is

--======================================================================================================================

  use  SYSTEM, TYPES, MEMORY, DRAW, TOOL_UTILS;

  type MENU			is private;
  NO_MENU				: constant MENU;

  type MBAR			is private;	 
  NO_MBAR				: constant MBAR;

  type MENU_ID			is new SHORT;							--| NUMERO DE MENU : CELUI DONNE A NEW_MENU (LOT 6P) ;
												--| 1 ET 2 SONT LES MENUS DU SYSTEME, 0 : AUCUN
  type LINE_ID			is new SHORT;							--| NUMERO DE LIGNE (0 : LE MENU ENTIER, SON TITRE)
  type COORD			is record MI :MENU_ID; LI :LINE_ID; end record;

  MENU_LINE_HEIGHT			: constant SHORT	:= 18;						--| HAUTEUR DE LA LIGNE DE MENU ITEM	
  MARK_WIDTH			: constant SHORT	:= 13;						--| ESPACE POUR UNE MARQUE COCHE AVANT LA CHAINE MENU	

  THE_END				: constant MENU_ID	:= 0;						--| CONSTANTE POUR INSERT

		--  INITIALIZATION AND ALLOCATION

  function  NEW_MENU		( NUMBER :MENU_ID; ENTITLED :STRING )			return MENU;	--| UN MENU SANS LIGNES, HORS DE LA BARRE
  function  GET_MENU		( RESOURCE_ID :SHORT )				return MENU;	--| PAS FAIT (PAS DE RESSOURCE 'MENU') : NO_MENU
  procedure DISPOSE_MENU		( THE_MENU :in out MENU );						--| LOT 6P : QUITTE LA BARRE, EST RENDU ; L'ARGUMENT
												--| REVIENT A NO_MENU

		--  FORMING THE MENUS

  procedure APPEND_MENU		( TO_MENU :in out MENU; DATA :STRING );					--| DES LIGNES, SEPAREES PAR ; OU RETOUR. ^C : ICONE
												--| (1 A 9) ; !C : MARQUE ; <C : STYLE (B, I, U, O,
												--| S) ; /C : EQUIVALENT CLAVIER ; ( : LIGNE
												--| INACTIVE ; UN TEXTE QUI COMMENCE PAR # : UNE
												--| SEPARATION. 31 LIGNES AU PLUS (LOT 6P)
  procedure ADD_RES_NAMES		( THE_MENU :in out MENU; THE_TYPE :RES_TYPE; AFTER_ITEM :LINE_ID );		--| PAS FAIT

		--  FORMING THE MENU BAR

  procedure INSERT_MENU		( THE_MENU :MENU; BEFORE :MENU_ID );					--| AVANT LE MENU DE NUMERO BEFORE, SINON A LA FIN ;
												--| RIEN SI LE NUMERO DU MENU EST 0 OU DEJA DANS LA
												--| BARRE. L'ECRAN N'EST PAS TOUCHE
  procedure DRAW_MENU_BAR;										--| LA BARRE DU PROGRAMME AU PREMIER PLAN
  procedure DELETE_MENU		( OF_ID :MENU_ID );							--| LE MENU DE CE NUMERO QUITTE LA BARRE
  procedure CLEAR_MENU_BAR;										--| IL NE RESTE QUE LES MENUS DU SYSTEME
  function  GET_NEW_M_BAR		( MENU_BAR_ID :SHORT )				return MBAR;	--| UNE BARRE NEUVE (LA RESSOURCE N'EST PAS LUE)
  function  GET_MENU_BAR								return MBAR;	--| LA BARRE DU PROGRAMME ELLE-MEME, PAS UNE COPIE
  procedure SET_MENU_BAR		( MB :MBAR );							--| MB DEVIENT LA BARRE DU PROGRAMME

		--  CHOOSING FROM A MENU

  function  MENU_SELECT		( START_PT :POINT )					return COORD;	--| LE NUMERO DU MENU ET LA LIGNE CHOISIE, SON TITRE
												--| RESTANT ALLUME ; SINON (0, 0)
  function  MENU_KEY		( CH :CHAR )					return COORD;	--| DE MEME, POUR UN EQUIVALENT CLAVIER (SANS LA CASSE)
  procedure HILITE_MENU		( OF_ID :MENU_ID );							--| ALLUME CE TITRE, ETEINT L'ANCIEN ; 0 : ETEINT

		--  CONTROLLING THE APPEARANCE OF ITEMS

  procedure SET_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :STRING );			--| LE TEXTE D'UNE LIGNE, SANS CARACTERES DE COMMANDE
  procedure GET_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :in out STR255 );
  procedure DISABLE_ITEM		( IN_MENU :MENU; ITEM :LINE_ID );					--| LA LIGNE 0 : LE MENU ENTIER (LOT 6P), SON TITRE
  procedure ENABLE_ITEM		( IN_MENU :MENU; ITEM :LINE_ID );					--| GRISE AU PROCHAIN DRAW_MENU_BAR
  procedure CHECK_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; CHECKED :BOOLEAN );
  procedure SET_ITEM_MARK		( IN_MENU :MENU; ITEM :LINE_ID; MARK_CHAR :CHAR );
  function  GET_ITEM_MARK		( IN_MENU :MENU; ITEM :LINE_ID )			return CHAR;
  procedure SET_ITEM_ICON		( IN_MENU :MENU; ITEM :LINE_ID; ICON :UBYTE );
  function  GET_ITEM_ICON		( IN_MENU :MENU; ITEM :LINE_ID )			return UBYTE;
  procedure SET_ITEM_STYLE		( IN_MENU :MENU; ITEM :LINE_ID; CH_STYLE :STYLE );
  function  GET_ITEM_STYLE		( IN_MENU :MENU; ITEM :LINE_ID )			return STYLE;

		--  MISCELLANEOUS ROUTINES

  procedure CALC_MENU_SIZE		( THE_MENU :MENU );
  function  COUNT_M_ITEM		( THE_MENU :MENU )					return SHORT;
  function  GET_M_HDL		( M :MENU_ID )					return MENU;	--| LE MENU DE CE NUMERO DANS LA BARRE DU PROGRAMME ;
												--| NO_MENU S'IL N'Y EST PAS, ET POUR CEUX DU SYSTEME
  procedure FLASH_MENU_BAR		( M :MENU_ID );							--| INVERSE CE TITRE ; TOUTE LA BARRE POUR 0
  procedure SET_MENU_FLASH		( COUNT :SHORT );

		--  MENU DEFINITION PROCEDURE

  -- PROCEDURE MY_MENU	( MESSAGE :SHORT; THE_MENU :MENU; MENU_RECT :OUT RECT;
  -- 		  HIT_PT :POINT; WHICH_ITEM :OUT SHORT );

------------------------------------------------------------------------------------------------------------------------
										pragma PAGE;
private
--......................................................................................................................

--				MENUS		PRIVATE

--......................................................................................................................

  MAX_MENUS			: constant MENU_ID	:= 16;						--| NOMBRE MAXIMAL DE MENUS	
  MAX_LINES			: constant LINE_ID	:= 31;						--| LOT 6P : 31 LIGNES, ET LA LIGNE 0 POUR LE MENU

  type ENABLINGS			is array ( LINE_ID range 0..MAX_LINES ) of BOOLEAN;
					pragma PACK ( ENABLINGS ); for ENABLINGS'SIZE use 32;

  type MENU_INFO			is record								--| TYPE POUR L'ENTETE DU MENU
                                          ID	: MENU_ID;						--| LOT 6P : LE NUMERO DONNE A NEW_MENU
				  WIDTH	: SHORT;							--| LARGEUR DU MENU
				  HEIGHT	: SHORT;							--| HAUTEUR DU MENU
				  ENABLED	: ENABLINGS;						--| TABLES DES AUTORISATIONS DE LIGNE
				  MENU_PROC	: SYSTEM.ADDRESS;					--| PROCEDURE DE REACTION
				end record;

  package MENS			is new MEMORY.TABLES ( MENU_INFO, CHAR, NATURAL );			--| POUR UNE ENTETE SUIVIE DE LA TABLE DE CARACTERES DECRIVANT TITRE ET LIGNES D'UN MENU
  type MENU			is new MENS.HDL;							--| DEFINITION PRIVEE

  NO_MENU				: constant MENU	:= null;


  type MENU_HOOK			is record								--| TYPE POUR LA TABLE DES MENUS MENTIONNES DANS LA BARRE
				  MENU_LEFT	: SHORT;						--| COORDONNEE DE DEBUT DU MENU (BORD GAUCHE) SUR LA BARRE DES MENUS
				  MNU	: MENU;							--| MENU ACCROCHE A LA BARRE
				end record;

  subtype MENU_NUMBER		is MENU_ID range 1..MAX_MENUS;

  type MBAR_HEAD			is record								--| TYPE POUR DECRIRE LA BARRE DE MENU
				  LAST_MENU	: MENU_ID;					--| NUMERO DU DERNIER MENU (AUSSI NOMBRE DE MENUS)
				  RIGHT_LAST_MENU	: SHORT;						--| COORDONNEE HORIZONTALE DE LA DROITE DU DERNIER MENU	
                                          PROG_MENU_VERSION : NATURAL;					--| LA VERSION DES MENUS DU SYSTEME QUE LA BARRE PORTE
                                          HILITED		: MENU_ID;					--| LOT 6P : LE NUMERO DU MENU ALLUME (0 : AUCUN)
				end record;

  package MBARS			is new MEMORY.TABLES ( MBAR_HEAD, MENU_HOOK, MENU_NUMBER );			--| POUR L'ALLOCATION DES BARRES DE MENU
  type MBAR			is new MBARS.HDL;							--| DEFINITION PRIVEE COMME DERIVATION DU TYPE BLOC JUSTE DEFINI

  NO_MBAR				: constant MBAR	:= null;

--======================================================================================================================
end				MENUS;						pragma PAGE;
--======================================================================================================================

			package		TEXT_EDIT			is

--======================================================================================================================

  use  SYSTEM, TYPES, MEMORY, DRAW, TOOL_UTILS;

  type JUSTIFICATION 		is ( LEFT_JUST, CENTER_JUST, RIGHT_JUST );

  subtype INSERT_POS		is NATURAL;
  type TE_REC			is record
				  DEST_RECT,   VIEW_RECT,   SEL_RECT	: RECT;
				  LINE_HEIGHT, FONT_ASCENT		: SHORT;
				  SEL_POINT			: POINT;
				  SEL_START,   SEL_END		: INSERT_POS;
				  WORD_BREAK,  CLICK_LOOP		: ADDRESS;
				  CLICK_TIME			: CALENDAR.TIME;
				  CLICK_LOC			: SHORT;
				  CARET_TIME			: DURATION;
				  CARET_STATE, CARET_BUSY,  ACTIVE	: BOOLEAN;
				  JUST				: JUSTIFICATION;
				  TE_LENGTH			: NATURAL;
				  H_TEXT				: STRING_HDL;
				  RECAL_BACK			: INTEGER;
				  RECAL_LINES, CLICK_STUFF, CR_ONLY	: SHORT;
				  TX_FONT				: SHORT;
				  TX_FACE				: STYLE;
				  TX_MODE				: TRANSFER_MODE;
				  TX_SIZE				: SHORT;
				  IN_PORT				: GRAF_PORT;
				  HIGH_HOOK,   CARET_HOOK		: ADDRESS;
				  NLINES				: NATURAL;
				end record;

  package TE_RECS			is new MEMORY.TABLES( TE_REC, NATURAL, POSITIVE );			--| ENTETE PUIS TABLE DES INDICES (POSITIFS) DES CARACTERES DEBUTS DE LIGNES
  subtype TE_HDL			is TE_RECS.HDL;
  function  "="			( T1, T2 :TE_HDL )					return BOOLEAN
    renames TE_RECS."=";

		--  INITIALIZATION AND ALLOCATION

  function  TE_NEW			( DEST_RECT, VIEW_RECT :RECT )			return TE_HDL;
  procedure TE_DISPOSE		( HTE :in out TE_HDL );

		--  ACCESSING THE TEXT OF AN EDIT RECORD

  procedure TE_SET_TEXT		( TEXT :STRING_HDL; HTE :in out TE_HDL );
  function  TE_GET_TEXT		( HTE :TE_HDL )					return STRING_HDL;

		--  INSERTION POINT AND SELECTION RANGE

  procedure TE_IDLE			( HTE :TE_HDL );
  procedure TE_CLICK		( PT :POINT; EXTEND :BOOLEAN; TEH :TE_HDL );
  procedure TE_SET_SELECT		( SEL_START, SEL_END :NATURAL; TEH :TE_HDL );
  procedure TE_ACTIVATE		( TEH :TE_HDL );
  procedure TE_DEACTIVATE		( TEH :TE_HDL );

		--  EDITING

  procedure TE_KEY			( KEY :CHAR; TEH :in out TE_HDL );
  procedure TE_CUT			( TEH :in out TE_HDL );
  procedure TE_COPY			( TEH :TE_HDL );
  procedure TE_PASTE		( TEH :in out TE_HDL );
  procedure TE_DELETE		( TEH :in out TE_HDL );
  procedure TE_INSERT		( TEXT :STRING; TEH :in out TE_HDL );

		--  TEXT DISPLAY AND SCROLLING

  procedure TE_SET_JUST		( JUST :JUSTIFICATION;  TEH :TE_HDL );
  procedure TE_UPDATE		( R_UPDATE :RECT; TEH :TE_HDL );
  procedure TEXT_BOX		( TEXT :STRING; BOX :RECT; JUST :JUSTIFICATION );
  procedure TE_SCROLL		( DH, DV :SHORT; TEH :TE_HDL );

		--  SCRAP HANDLING

  procedure TE_FROM_SCRAP;
  procedure TE_TO_SCRAP;
  function  TE_SCRAP_HDL							return HDL;
  function  TE_GET_SCRAP_LENGTH						return LONG;
  procedure TE_SET_SCRAP_LENGTH	( LENGTH :LONG );

		--  ADVANCED ROUTINES

  procedure SET_WORD_BREAK		( W_BRK_PROC :ADDRESS; TEH :TE_HDL );
  procedure SET_CLICK_LOOP		( CLICK_PROC :ADDRESS; TEH :TE_HDL );
  procedure TE_CAL_TEXT		( TEH :in out TE_HDL );

--======================================================================================================================
end				TEXT_EDIT;					pragma PAGE;
--======================================================================================================================

			package		DIALOGS			is

--======================================================================================================================

  use SYSTEM, TYPES, MEMORY, DRAW, EVENTS, WINDOWS, TEXT_EDIT;

  type ITEM_ID			is range 0..SHORT'LAST;						--| IDENTIFICATEUR D'ITEM DE DIALOGUE
  subtype ITEM_NUM			is ITEM_ID range 1..ITEM_ID'LAST;					--| NUMERO EFFECTIF D'ITEM EXISTANT

  NO_ITEM_ID			: constant ITEM_ID	:= 0;
  OK				: constant ITEM_ID	:= 1;						--| LE BOUTON OK OU LE CONTROLE PAR DEFAUT
  CANCEL				: constant ITEM_ID	:= 2;						--| LE BOUTON ANNULER

  type ITEM_TYPE			is ( BUTTON, CHECK, RADIO, USER_CONTROL,
                                             STATIC_TEXT, EDIT_TEXT,
                                             ICON_ITEM, PICT_ITEM, USER_ITEM );

  type DIALOG_RECORD		is record
                                          WIN		: WINDOWS.WINDOW;					--| LA FENETRE ASSOCIEE
                                          TEXT_H		: TE_HDL;						--| L'EDITEUR DU CHAMP DE SAISIE COURANT (LOT 6Q :
												--| DE LUI SEUL ; SON TEXTE EST CELUI DE L'ITEM)
                                          EDIT_FIELD	: ITEM_ID;					--| LE CHAMP DE SAISIE COURANT, 0 : AUCUN
                                          EDIT_OPEN	: BOOLEAN;					--| SON EDITEUR EST ACTIF (LA FRAPPE Y VA)
                                          A_DEF_ITEM	: SHORT;						--| LE BOUTON PAR DEFAUT (RETOUR, ENTREE)
                                          ICONE		: MEMORY.HDL;					--| LOT 6Q : L'ICONE D'UNE ALERTE (NULLE : AUCUNE)
                                          CONTOUR		: BOOLEAN;					--| LOT 6Q : LE BOUTON PAR DEFAUT EST ENTOURE (ALERTE)
                                        end record;

  type ITEM_RECORD			is record								--| ELEMENT DE DIALOGUE EN MEMOIRE
                                          KIND		: ITEM_TYPE;
                                          ENABLED		: BOOLEAN;					--| ACTIF : MODAL_DIALOG REND SON NUMERO
                                          BOUNDS		: RECT;						--| LIMITES DE L'ITEM (DECALEES DE 16384 S'IL EST CACHE)
                                          H		: MEMORY.HDL;					--| LE CONTROLE, LE TEXTE (STRING_HDL), L'ICONE, OU
												--| L'ADRESSE D'UNE VARIABLE QUI PORTE CELLE DE LA
												--| PROCEDURE D'UN ITEM UTILISATEUR
                                        end record;

  package DIALOGS_HDLS		is new MEMORY.TABLES( DIALOG_RECORD, ITEM_RECORD, ITEM_NUM );
  subtype DIALOG			is DIALOGS_HDLS.HDL;
  function "="			( D1, D2 :DIALOG )				return BOOLEAN
    renames DIALOGS_HDLS."=";
  NO_DIALOG			: constant DIALOG	:= null;						--| LOT 6Q : LE DIALOGUE NUL (RESSOURCE ABSENTE, ET
												--| CE QUE REND DISPOSE_DIALOG)

  type STAGE_NUM			is range 0..3;				for STAGE_NUM'SIZE use 2;
  type STAGE			is record
                                          BOLD_ITM, BOX_DRWN:BOOLEAN;						--| BOLD_ITM : LE BOUTON PAR DEFAUT EST L'ITEM 1 (OK),
												--| SINON L'ITEM 2 (ANNULER) ; BOX_DRWN : LA BOITE
												--| EST MONTREE A CE STADE
                                          SOUND		:STAGE_NUM;					--| LE NUMERO DU SON
                                        end record;				pragma PACK (STAGE);
  type STAGE_LIST			is array ( STAGE_NUM ) of STAGE;		pragma PACK( STAGE_LIST );

  type DIALOG_TEMPLATE		is record
                                          TITLE_IDX	: SHORT;						--| INDICE DE LA CHAINE TITRE DANS LA STR# ; <= 0 :
												--| PAS DE TITRE, CADRE D'ALERTE
                                          STRS_ID		: SHORT;						--| RES ID DE STR# (TITRE, CONTENU DES BOUTONS...)
                                          BOUNDS		: RECT;
                                          PROC_ID		: SHORT;						--| LE CADRE D'UN DIALOGUE A TITRE
                                          VISIBLE		: BOOLEAN;
                                          GO_AWAY		: BOOLEAN;
                                          STAGES		: STAGE_LIST;					--| LES QUATRE STADES D'UNE ALERTE
                                          REF_CON		: MEMORY.HDL;					--| PLACE LIBRE
                                        end record;

  type ITEM_TEMPLATE		is record								--| ELEMENT DE DIALOGUE DANS LE MODELE RESSOURCE
                                          KIND		: ITEM_TYPE;
                                          ENABLED		: BOOLEAN;
                                          ID		: SHORT;						--| LE NUMERO DE LA CHAINE DANS LA STR# (BOUTONS,
												--| CASES, TEXTES), SINON LE RES ID (ICONE, IMAGE)
                                          BOUNDS		: RECT;						--| LIMITES DE L'ITEM
                                        end record;
  package DLOGS			is new MEMORY.TABLES ( DIALOG_TEMPLATE, ITEM_TEMPLATE, ITEM_NUM );

  type STANDARD_ICON		is ( STOP, NOTE, ATTENTION );

  STD_FILTER_PROC			: ADDRESS;							--| LE FILTRE STANDARD (PROFIL DE MY_FILTER, PLUS BAS)

                    --  INITIALIZATION

  procedure ERROR_SOUND		( SOUND_PROC :ADDRESS );						--| LA PROCEDURE DE SON DU PROGRAMME ; NULLE : LE
												--| SILENCE (LOT 6Q)
  procedure SET_DA_FONT		( FONT_NUM :SHORT );						--| LA POLICE DES DIALOGUES CREES ENSUITE

                    --  CREATING AND DISPOSING OF DIALOGS

  function  NEW_DIALOG		( TEMPLATE :DLOGS.HDL; BEHIND :WINDOW := NO_WINDOW )	return DIALOG;	--| LE PORT DU DIALOGUE DEVIENT COURANT ; LE PREMIER
												--| CHAMP DE SAISIE EST COURANT, TOUT SELECTIONNE.
												--| MODELE NUL : NO_DIALOG (LOT 6Q)
  function  GET_NEW_DIALOG		( DIALOG_ID :SHORT; BEHIND :WINDOW := NO_WINDOW )		return DIALOG;	--| RESSOURCE 'DLOG' ABSENTE : NO_DIALOG (LOT 6Q)
  procedure DISPOSE_DIALOG		( THE_DIALOG :in out DIALOG );					--| FENETRE, CONTROLES, EDITEUR ET TEXTES RENDUS ;
												--| L'ARGUMENT REVIENT A NO_DIALOG (LOT 6Q)
  procedure COULD_DIALOG		( DIALOG_ID :SHORT );
  procedure FREE_DIALOG		( DIALOG_ID :SHORT );

                    --  HANDLING DIALOG EVENTS

  function  MODAL_DIALOG		( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC )	return ITEM_ID;	--| L'ITEM ACTIF TOUCHE ; 0 POUR NO_DIALOG. LOT 6Q :
												--| LA FRAPPE DANS UN CHAMP ACTIF REND LE CHAMP A
												--| CHAQUE TOUCHE ; TAB PASSE AU CHAMP SUIVANT ; LE
												--| FILTRE STANDARD REND LE BOUTON PAR DEFAUT POUR
												--| RETOUR ET ENTREE, L'ITEM 2 POUR ECHAP ET
												--| COMMANDE-POINT, SI C'EST UN BOUTON ACTIF ; UN
												--| CLIC HORS DU DIALOGUE FAIT LE SON 1
  function  IS_DIALOG_EVENT		( THE_EVENT :EVENT_RECORD )				return BOOLEAN;
  function  FIND_D_ITEM		( PT :POINT; DANS :DIALOG )				return ITEM_ID;	--| LE PREMIER ITEM QUI CONTIENT PT (LOCAL), 0 SINON
  procedure DIALOG_SELECT		( THE_EVENT :EVENT_RECORD; THE_DIALOG :DIALOG;				--| HIT : L'ITEM ITEM_HIT EST TOUCHE ET ACTIF. LE
                                          ITEM_HIT :out ITEM_ID; HIT :out BOOLEAN );				--| PORT COURANT EST RENDU (LOT 6Q)
  procedure DLG_CUT			( THE_DIALOG :DIALOG );
  procedure DLG_COPY		( THE_DIALOG :DIALOG );
  procedure DLG_PASTE		( THE_DIALOG :DIALOG );
  procedure DLG_DELETE		( THE_DIALOG :DIALOG );
  procedure DRAW_DIALOG		( THE_DIALOG :DIALOG );						--| LOT 6Q : QUEL QUE SOIT LE PORT COURANT, QUI EST
												--| RENDU, COMME LA DECOUPE DU PORT DU DIALOGUE
  procedure UPDATE_DIALOG		( THE_DIALOG :DIALOG; RGN_UPDATE : RGN_HDL );				--| DANS LA REGION SEULEMENT

                    --  INVOKING ALERTS

  function  ALERT			( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;	--| L'ITEM TOUCHE ; 0 SI LE STADE N'A PAS DE BOITE
  function  STOP_ALERT		( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;	--| OU SI LA RESSOURCE 'DLOG' MANQUE. LOT 6Q : LE
  function  NOTE_ALERT		( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;	--| BOUTON PAR DEFAUT DU STADE EST ENTOURE D'UN TRAIT
  function  CAUTION_ALERT		( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;	--| EPAIS ; LE PORT COURANT EST RENDU
  procedure COULD_ALERT		( ALERT_ID :SHORT );
  procedure FREE_ALERT		( ALERT_ID :SHORT );

                    --  MANIPULATING ITEMS IN DIALOGS AND ALERTS

  procedure PARAM_TEXT		( PARAM0 :STRING; PARAM1, PARAM2, PARAM3 :STRING := "" );			--| LOT 6Q : LES ^0 A ^3 DES TEXTES FIXES SONT
												--| REMPLACES AU TRACE, TOUTES LES OCCURRENCES ; LES
												--| TEXTES SONT CEUX DU PROGRAMME
  procedure GET_D_ITEM		( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;					--| HORS DE LA TABLE : UN ITEM UTILISATEUR INACTIF,
                                          ITEM_TYP :out ITEM_TYPE; ENABLED :out BOOLEAN;				--| SANS POIGNEE, DE BOITE VIDE (LOT 6Q)
                                          ITEM :out HDL; BOX :out RECT );
  procedure SET_D_ITEM		( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;					--| HORS DE LA TABLE : RIEN (LOT 6Q) ; RIEN N'EST
                                          ITEM_TYP :ITEM_TYPE; ENABLED :BOOLEAN; ITEM :HDL; BOX :RECT );		--| TRACE
  procedure HIDE_D_ITEM		( THE_DIALOG: DIALOG; THE_ITEM :ITEM_NUM );				--| LOT 6Q : LE CONTROLE EST CACHE AUSSI
  procedure SHOW_D_ITEM		( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM );
  procedure GET_I_TEXT		( ITEM :HDL; TEXT :in out STR255 );					--| LES 255 PREMIERS CARACTERES AU PLUS
  procedure SET_I_TEXT		( ITEM :HDL; TEXT : STRING );						--| LOT 6Q : L'ITEM EST RETRACE
  procedure SEL_I_TEXT		( THE_DIALOG :DIALOG; ITEM_NO :ITEM_NUM; STRT_SEL, END_SEL :NATURAL );	--| UN CHAMP DE SAISIE VISIBLE : IL DEVIENT COURANT
  function  GET_ALRT_STAGE								return SHORT;	--| 0 A 3 ; -1 AVANT LA PREMIERE ALERTE
  procedure RESET_ALRT_STAGE;
  procedure SET_DIALOG_ICON		( THE_DIALOG :DIALOG; THE_ICON :TOOL_UTILS.ICON_HDL );			--| LOT 6S : L'ICONE DU DIALOGUE, TRACEE AVEC LUI A
												--| CHAQUE FOIS, EN HAUT A GAUCHE (DE 20, 10 A 52,
												--| 42) COMME CELLE D'UNE ALERTE ; NULLE : AUCUNE.
												--| L'ICONE N'EST PAS RENDUE AVEC LE DIALOGUE

-- USER_ITEM PROCEDURE

  -- PROCEDURE MY_ITEM        ( THE_WINDOW :WINDOW; ITEM_NO :ITEM_NUM );					--| LE PORT DU DIALOGUE EST COURANT, SA DECOUPE
												--| REDUITE A LA BOITE DE L'ITEM
-- SOUND PROCEDURE

  -- PROCEDURE MY_SOUND       ( SOUND_NO :SHORT );							--| 0 A 3

-- FILTER_PROC FOR MODAL DIALOGS AND ALERTS

  -- PROCEDURE MY_FILTER      ( THE_DIALOG :DIALOG; THE_EVENT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );	--| GOT : L'EVENEMENT EST TRAITE ; AVEC UN ITEM, IL
												--| EST RENDU ; AVEC L'ITEM 0, LA BOUCLE CONTINUE

--======================================================================================================================
end				DIALOGS;						pragma PAGE;
--======================================================================================================================

			package		FILES			is

--======================================================================================================================

  use SYSTEM, TYPES, MEMORY, DRAW, WINDOWS, TOOL_UTILS, DEVICES;
												--| PARTITION ET VOLUME SONT VISIBLES POUR POUVOIR PASSER DANS UN MESSAGE DE DISK_INSERTED EVENT
  type VOLUME			is range 0..8;							--| REF DE VOLUME VOLUME (UNE RESERVE AVEC INFORMATIONS DE GESTION DES FOLDERS ET FICHIERS)
  NO_VOLUME			: constant VOLUME		:= 0;					--| POUR INDIQUER UNE ABSENCE DE VOLUME

  type FOLDER			is private;							--| TYPE PRIVE POUR LE FOLDER (LE FOLDER CONTIENT UNE INDICATION DU VOLUME)
  NO_FOLDER			: constant FOLDER;							--| POUR INDIQUER UNE ABSENCE DE FOLDER

  type FILE_TYPE			is private;
  function  "="			( F1, F2 :FILE_TYPE )				return BOOLEAN;
 
		--  OPERATIONS SUR LES VOLUMES

  procedure FORMAT			( PER :PERIPHERAL; VOL_NAME :STRING );					--| FORMATTAGE D'UNE PARTITION
  function  MOUNT			( PER :PERIPHERAL )					return VOLUME;	--| MONTAGE D'UNE PARTITION
  procedure FLUSH_VOL		( VOL :VOLUME );							--| ECRITURE DES TAMPONS SUR LE VOLUME
  procedure UNMOUNT			( VOL :in out VOLUME );
  procedure OFFLINE			( VOL :VOLUME );
  procedure EJECT			( VOL :VOLUME );
  procedure SET_EXTERNAL_DATA		( DATA :ADDRESS; FOR_VOLUME :VOLUME );
  function  GET_EXTERNAL_DATA		( OF_VOLUME :VOLUME )				return ADDRESS;

		--  ACCES AUX VOLUMES

  function  FIRST_VOLUME								return VOLUME;	--| DONNE LE PREMIER VOLUME DE LA LISTE DES VOLUMES MONTES
  function  NEXT_VOL		( TO_VOLUME :VOLUME )				return VOLUME;	--| DONNE LE VOLUME SUIVANT CELUI DONNE DANS LA LISTE DES VOLUMES MONTES
  function  VOLNAMED		( NOM :STRING )					return VOLUME;	--| VOLUME TROUVE PAR NOM SUR L'ENSEMBLE DES SUPPORTS
  function  PARVOL			( OFFOLDER :FOLDER)					return VOLUME;	--| VOLUME DANS LEQUEL EST LE FOLDER

		--  INFORMATIONS SUR LES VOLUMES

  procedure NAME_OF_VOL		( VOL :VOLUME; NAME :in out FILNAM );					--| DONNE LE NOM D'UN VOLUME
  function  VOL_PERIPHERAL		( OF_VOLUME :VOLUME )			return DEVICES.PERIPHERAL;	--| PERIPHERIQUE DU VOLUME
  function  ROOT_FOLDER		( OF_VOLUME :VOLUME )				return FOLDER;

		--  OPERATIONS SUR LES FICHIERS

  type FILE_MODE			is ( IN_FILE, OUT_FILE, INOUT_FILE );

												--| LOT 6H : DANS UN DOSSIER, DEUX NOMS NE PEUVENT PAS ETRE EGAUX A LA CASSE PRES ; UN NOM EST TROUVE DANS TOUTE CASSE ET RENDU COMME IL A ETE ECRIT
  procedure CREATE			( PATH_NAME :STRING; FROM_FOLDER :FOLDER := NO_FOLDER );			--| CREATION DE FICHIER (OU DE DOSSIER SI NOM FINI EN ':') SANS OUVERTURE
  procedure OPEN			( FILE :in out FILE_TYPE; MODE :FILE_MODE; NAME :STRING;			--| OUVERTURE DE FICHIER
 	  			  FORM :STRING:= ""; FROM_FOLDER :FOLDER := NO_FOLDER);			--| >> UN NOM COMMENÇANT PAR # INDIQUE LA PARTIE RESSOURCE
  procedure CLOSE			( FILE :in out FILE_TYPE );						--| FERMETURE DE FICHIER (DATA OU RESSOURCE)
  procedure CAT_DELETE		( PATH_NAME :STRING; FROM_FOLDER :in out FOLDER );			--| DESTRUCTION DE DOSSIER OU FICHIER SANS AVOIR A OUVRIR UN FICHIER
  procedure DELETE			( FILE :in out FILE_TYPE );						--| DESTRUCTION D'UN ELEMENT CATALOGUE (FICHIER OU REPERTOIRE, PAR NOM OU PAR INDICE)
  function  INDEX			( FILE :FILE_TYPE )					return NATURAL;	--| LA MARQUE : DECALAGE EN OCTETS DEPUIS LE DEBUT DU FICHIER, 0 AU DEBUT (LOT 6H : ETAIT POSITIVE, LE DEBUT ETAIT INACCESSIBLE)
  procedure SET_INDEX		( FILE :FILE_TYPE; TO :NATURAL );					--| POSE LA MARQUE ; AU-DELA DE LA FIN, LA PROCHAINE ECRITURE ALLONGE LE FICHIER
  function  SIZE			( FILE :FILE_TYPE )					return NATURAL;	--| REND LA FIN DE FICHIER (LOGIQUE)
  procedure SET_SIZE		( FILE :FILE_TYPE; LEOF :NATURAL );					--| IMPOSE LA FIN DE FICHIER (LOGIQUE)
  function  MODE			( FILE :in FILE_TYPE )				return FILE_MODE;
  function  NAME			( FILE :in FILE_TYPE )				return STRING_HDL;
  function  FORM			( FILE :in FILE_TYPE )				return STRING_HDL;
  function  IS_OPEN			( FILE :in FILE_TYPE )				return BOOLEAN;
  procedure ALLOCATE		( FILE :FILE_TYPE; SIZE :in out POSITIVE;				--| ALLOUE DE L'ESPACE AU FICHIER ACCEDE
 	  			  CONTIGUS :BOOLEAN:= FALSE );
  procedure FLUSH_FILE		( FILE :FILE_TYPE );						--| ECRIT TOUS LES TAMPONS DU FICHIER SUR LE VOLUME
  function  VOLOF			( FILE :FILE_TYPE )					return VOLUME;	--| DONNE LE VOLUME SUR LEQUEL EST LE FICHIER ACCEDE
  function  SAME_FILE		( F1, F2 :FILE_TYPE )				return BOOLEAN;	--| LOT 6J : VRAI SI LES DEUX CHEMINS D'ACCES, OUVERTS, SONT SUR LA MEME PARTIE DU MEME FICHIER
  procedure CLOSE_FILES_OF	      ( OWNER :NOYAU.TSK );							--| LOT 6K : FERME LES CHEMINS D'ACCES QUE LA TACHE OWNER A OUVERTS, SUR TOUS LES VOLUMES
												--| (LE SEGMENT LOADER, A LA FIN D'UN PROGRAMME)

  generic
    type ANYTHING is limited private;
  procedure INPUT			( FILE :FILE_TYPE; A :out ANYTHING );					--| LECTURE DE QUELQUE CHOSE A LA MARQUE COURANTE
  generic
    type ANYTHING is limited private;
  procedure OUTPUT			( FILE :FILE_TYPE; A :ANYTHING );					--| ECRITURE DE QUELQUE CHOSE A LA MARQUE COURANTE

		--  MOUVEMENTS DE DOSSIERS ET FICHIERS

  function  ACCESS_FOLDER		( PATH_NAME :STRING; FROM_FOLDER :FOLDER )		return FOLDER;	--| ACCEDE A UN DOSSIER A PARTIR D UN AUTTRE AVEC CHEMIN
  procedure RENAME			( OLD_NAME, NEW_NAME :STRING; FROMFOLDER :FOLDER );			--| RENOMMER UN DOSSIER
  procedure CAT_MOVE		( NOM :STRING; FROMFOLDER :FOLDER; TOFOLDER :FOLDER );			--| DEPLACER UN DOSSIER OU UN FICHIER

  NOPARTITION, 	VOLNOTFOUND,	NAMENOTSIMPLE,							--| UN NOM DE FICHIER AVEC CHEMIN A ETE DONNE ALORS QUE C'EST INTERDIT
  VOLONLINE,	VOLOFFLINE,	VOLEJECTED,	VOLUME_INCORRECT,	TOO_MANY_VOLUMES,			--| VOLUME DEJA MONTE	LE VOLUME EST HORS LIGNE	LE VOLUME EST DEJA EJECTE	LE RECTYPE DU VOLINFO PAS $564D
  VOLUMEVERROUILLEPARFICHIERSOUVERTS,									--| DES FICHIERS OUVERTS EMPECHENT LE SYSTEME DE METTRE OFFLINE UN VOLUME
  NO_SUCH_PERIPHERAL,										--| LECTEUR INEXISTANT (NUMERO DE LECTEUR INEXACT)
  CHEMININCORRECT,											--| LE NOM DE FICHIER OU DE DOSSIER EST INCORRECT (LONGUEUR NULLE)
  NOMEXISTANT,											--| UN FICHIER OU UN DOSSIER EXISTE DEJA
  DISKFULL,											--| PLUS DE PLACE DISQUE POUR L'ALLOCATION FICHIER
  BAFICHIERINEXISTANT,										--| LE BLOC D'ALLOCATION FICHIER N'EXISTE PAS (NEGATIF)
  DIRNOTEMPTY,											--| LE BLOC D'ALLOCATION FICHIER N'EXISTE PAS (NEGATIF)
  INTERNALEXCEPTION		: exception;
										pragma PAGE;
-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

--		OPERATIONS SPECIALES VOLUMES

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

  use SYSTEM;

  type FIL_ID			is new SHORT;			for FIL_ID'SIZE  use 2*STORAGE_UNIT;	--| IDENTIFICATEUR DE FICHIER
  type FOL_ID			is new SHORT;			for FOL_ID'SIZE  use 2*STORAGE_UNIT;	--| IDENTIFICATEUR DE DOSSIER


  type LOB_OFS			is new LONG  range 0 .. (2**31 - 1);	for LOB_OFS'SIZE use 4*STORAGE_UNIT;	--| TYPE POUR LE REPERAGE SUR LES BLOCS LOGIQUES D'UN SUPPORT
  subtype LOB_SIZ			is LOB_OFS   range 0 .. LOB_OFS'LAST;					--| SOUS TYPE POUR LES TAILLES EXPRIMEES EN NOMBRE DE BLOCS LOGIQUES
  subtype LOB			is LOB_OFS   range 1 .. LOB_OFS'LAST;					--| SOUS TYPE NUMERO DE BLOC LOGIQUE (DE 1 AU NOMBRE DE BLOCS SUR LE SUPPORT MOINS 1)

  type ALB_OFS			is new SHORT range 0 .. 32_767;	for ALB_OFS'SIZE use 2*STORAGE_UNIT;	--| TYPE POUR LE REPERAGE SUR LES BLOCS D'ALLOCATION (GROUPES DE BLOCS LOGIQUES CONTIGUS)
  subtype ALB_SIZ			is ALB_OFS   range 0 .. ALB_OFS'LAST;					--| SOUS TYPE POUR LES TAILLES EXPRIMEES EN NOMBRE DE BLOCS D'ALLOCATION
  subtype ALB			is ALB_OFS   range 1 .. ALB_OFS'LAST;					--| TYPE NUMERO DE BLOC D'ALLOCATION

  type VOL_PROPERTY			is ( IS_OFFLINE );
  type VOL_FLAGS			is array( VOL_PROPERTY ) of BOOLEAN;
  type VOL_INFO			is record
				  CREATION_DATE,							--| DATE D'INITIALISATION
				  MODIF_DATE,							--| DATE DE DERNIERE MODIFICATION
				  BACKUP_DATE	: CALENDAR.TIME;					--| DATE DE DERNIERE SAUVEGARDE
				  FLAGS		: VOL_FLAGS;					--| ATTRIBUTS DE VOLUME
				  MAPSTART  	: LOB;						--| PREMIER BLOC DE LA VOLBITMAP
				  LOB_IN_ALB	: LOB_SIZ;					--| TAILLE DU BLOC D'ALLOCATION (EN BLOCS PHYSIQUES)
				  ALLOCATION,							--| NOMBRE DE BLOCS D'ALLOCATION PRIS A CHAQUE ALLOCATION
				  NBOFALB,							--| NOMBRE TOTAL DE BLOCS D'ALLOCATION DU VOLUME
				  NBOFFREEALB	: ALB_SIZ;					--| NOMBRE DE BLOCS D'ALLOCATION LIBRES
				  IDLIBRE		: FIL_ID;						--| PROCHAIN NUMERO DE FICHIER
				  WRITECOUNT	: LONG;						--| NOMBRE D'ECRITURES
				  NBOFFOLDERS,							--| NOMBRE TOTAL DE FOLDERS
				  NBOFFILES	: SHORT;						--| NOMBRE TOTAL DE FICHIERS
				end record;

  function  GET_VOL_INFO		( OFVOLUME :VOLUME )		return VOL_INFO;
  procedure SET_VOL_INFO		( VI :VOL_INFO; FORVOLUME :VOLUME );
  procedure PRINTTREES		( V :VOLUME );
										pragma PAGE;

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

--		OPERATIONS SPECIALES FICHIERS

-- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

  type FINFOATTRIB			is
				( INVISIBLE,	BUNDLE,		OPENED,		ON_DESK,		--| BITS POUR LES INDICATEURS DE L'INFO (LE BIT 0 EST RESERVE POUR LE MODIFIED BIT DES LISTES BUREAU)
				IN_FOLDER,	IN_TRASH,		MODIFIED,		RIEN7,		--| POUR LES REPERTOIRES
		-- INDICATEURS POUR LE BUREAU
				INITED,		RIEN9,		IS_OFF_LINE,	MOUSE_IS_OVER,	--| INITED : LIASSE (BUNDLE) DEJA ENREGISTREE DANS LE Desktop DU VOLUME (LOT 4C)
										--| MIS A 1 SI L'ELEMENT EST HORS LIGNE MIS A 1 SI LA SOURIS EST AU DESSUS DE L'ELEMENT (TEMPORAIRE POUR LES DEPLACEMENTS)
				TO_DELETE,							--| MIS A 1 SI L'ELEMENT EST A DETRUIRE
				INFO_OPEN,							--| MIS A 1 SI UNE FENETRE INFORMATION EST OUVERTE
				RIEN14,								--| MIS A 1 SI L'ELEMENT EST OUVERT (A UNE FENETRE SI DIR OU TRASH, LANCE SI EXE OU FIL)
				SELECTED );							--| MIS A 1 SI L'ELEMENT EST SELECTIONNE
  type FINFOFLAGS			is array( FINFOATTRIB ) of BOOLEAN;
						pragma PACK( FINFOFLAGS ); for FINFOFLAGS'SIZE use 16;

  type ELTTYPE			is ( FILE_ELT, FOLDER_ELT );						--| GENRE D'ELEMENT DU CATALOGUE
  type FINFO ( ELTYP :ELTTYPE := FILE_ELT )
				is record								--| UN ELEMENT DE LISTE CONTIENT L'INFORMATION SUIVANTE
				  ICON_LOCUS		: DRAW.POINT;				--| SITUATION DE L'ICONE DU FICHIER DANS LA FENETRE
				  ICON_ID			: SHORT;					--| IDENTIFICATEUR DE L'ICONE (ON UTILISE UN NOM COURT)
				  VALENCE			: UBYTE;					--| VOLONTAIREMENT PAS PLUS DE 255 ELEMENTS (ÇA SUFFIT DANS UN DOSSIER ! )
				  FLAGS			: FINFOFLAGS;				--| INDICATEURS (INVISIBLE, BUNDLE) ET SITUATION (DESK, FOLDER, TRASH)
				  AWAY_FROM		: FOL_ID;					--| IDENTIFICATEUR DU REPERTOIRE ORIGINE SI ELEMENT SUR LE BUREAU
				  CREATION_DATE,
				  MODIF_DATE		: CALENDAR.TIME;				--| DATES DE CREATION, MODIFICATION, SAUVEGARDE	
				  case ELTYP is
				  when FILE_ELT   =>						--| POUR UN ELEMENT FICHIER
				    IFIL			: FIL_ID;					--| IDENTIFICATEUR DU FICHIER
				    FILETYPE		: TYPES.OS_TYPE;
				    CREATOR		: TYPES.OS_TYPE;				--| TYPE ET CREATEUR DU FICHIER
				  when FOLDER_ELT =>
				    IFOL			: FOL_ID;
				    OPEN_CHAIN		: FOL_ID;					--| IDENTIFICATEUR DU REPERTOIRE SUIVANT A OUVRIR
				    WIN			: WINDOWS.WINDOW;				--| FENETRE DE L'ELEMENT S'IL EST OUVERT
				    WIN_PORT_RECT		: DRAW.RECT;				--| RECTANGLE DE LA FENETRE REPERTOIRE
				    SCROLL_POS		: DRAW.POINT;				--| POSITION DE DEROULEMENT DES ELEMENTS DE LA FENETRE
				  when others=> null;
				  end case;
				end record;
							for FINFO'SIZE use 60*STORAGE_UNIT;

  type CAT_ELTTYPE			is ( FILE_ELT, FOLDER_ELT );						--| GENRE D'ELEMENT DU CATALOGUE
  type CATINFO ( ELTTYPE :CAT_ELTTYPE := FILE_ELT )	is record
				  IPARENT			: FOL_ID;					--| IDENTIFICATEUR DU FOLDER PARENT
				  NAME			: FILNAM;					--| NOM DE L'ELEMENT (RENDU EN ACCES INDEXE COMME EN ACCES PAR NOM)
				  case ELTTYPE is
				  when FOLDER_ELT =>
				    IFOL			: FOL_ID;					--| IDENTIFICATEUR DU FOLDER
				    FOL_ATTRIBS		: FINFOFLAGS;
				    VALENCE		: UBYTE;
				  when FILE_ELT   =>
				    FIL_ATTRIBS		: FINFOFLAGS;
				    ACCESSNB		: SBYTE;					--| NOMBRE D'ACCES
				    IFIL			: FIL_ID;					--| IDENTIFICATEUR DU FICHIER
				    DAT_ALB1		: ALB;					--| NUMERO DU PREMIER BLOC D'ALLOCATION DATA
				    DAT_LOGLEN,							--| LONGUEUR LOGIQUE DATA
				    DAT_PHYLEN		: LONG;					--| LONGUEUR PHYSIQUE DATA
				    RES_ALB1		: ALB;					--| NUMERO DU PREMIER BLOC D'ALLOCATION RESSOURCE
				    RES_LOGLEN,							--| LONGUEUR LOGIQUE RESSOURCE
				    RES_PHYLEN		: LONG;					--| LONGUEUR PHYSIQUE RESSOURCE
				    ALLOC	: ALB_SIZ;						--| TAILLE D'ALLOCATION EN BLOCS D'ALLOCATION)
				  end case;
				end record;

  procedure GET_F_INFO	( PATH_NAME :STRING; FROM_FOLDER :FOLDER; FI :in out FINFO );
  procedure SET_F_INFO	( PATH_NAME :STRING; FROM_FOLDER :FOLDER; FI :FINFO );
  function  GET_CAT_INFO	( PATH_NAME :STRING; FROM_FOLDER :FOLDER; INDEX :NATURAL:= 0 )	return CATINFO;
												--| INDEX > 0 : N-IEME ELEMENT (PAR ORDRE DE NOM) DU DOSSIER DESIGNE ; END_ERROR AU-DELA DU DERNIER
  procedure SET_CAT_INFO	( PATH_NAME :STRING; FROM_FOLDER :FOLDER; THE_CATINFO :CATINFO );

------------------------------------------------------------------------------------------------------------------------
										pragma PAGE;
private
--......................................................................................................................

--				FILES		PRIVATE

--......................................................................................................................

  MAX_VOLUMES			: constant		:= 8;					--| 8 VOLUMES, CA DEVRAIT SUFFIRE POUR UN PETIT SYSTEME
  subtype VCB_INDEX			is VOLUME range 1..8;

  MAX_OFILES			: constant		:= 255;					--| 255 FICHIERS OUVERTS SIMULTANEMENT AUSSI
  type OFILE_NUMBER			is range 0..MAX_OFILES;
  subtype OFILE			is OFILE_NUMBER range 1..MAX_OFILES;

  type FLOB_OFS			is new LONG range 0 .. LONG'LAST;					--| DECALAGE EN BLOCS LOGIQUES
  subtype FLOB_SIZ			is FLOB_OFS range 0..FLOB_OFS'LAST;					--| SOUS TYPE POUR LES TAILLES EXPRIMEES EN NOMBRE DE BLOCS FICHIER
  subtype FLOB			is FLOB_OFS range 1..FLOB_OFS'LAST;					--| SOUS TYPE NUMERO DE BLOC LOGIQUE FICHIER


  type FILE_TYPE			is record
				  VOL	: VOLUME	:= 0;						--| VOLUME DU FICHIER	
				  IDX	: OFILE	:= 1;						--| ACCES AU BLOC DE CONTROLE
				end record;


  type FOLDER			is record
				  VOL	:  VOLUME;
				  ID	:  FOL_ID;
				end record;
  NO_FOLDER			:  constant FOLDER	:= ( NO_VOLUME, 0 );				--| POUR INDIQUER UNE ABSENCE DE FOLDER

  procedure  FILE_INPUT	( FILE :FILE_TYPE; SIZE :POSITIVE; A :ADDRESS );
  procedure  FILE_OUTPUT	( FILE :FILE_TYPE; SIZE :POSITIVE; A :ADDRESS );
  
------------------------------------------------------------------------------------------------------------------------
end				FILES;						pragma PAGE;
--======================================================================================================================

			package		RESOURCES			is

--======================================================================================================================

  use TYPES, MEMORY, FILES;

		--  RESOURCE ATTRIBUTES

  type RES_ATTR			is ( RES_CHANGED, RES_PRELOAD, RES_PROTECTED,
		 		     RES_LOCKED, RES_PURGEABLE, RES_SYS_HEAP );

  type RES_ATTRS			is array( RES_ATTR ) of BOOLEAN;
					pragma PACK( RES_ATTRS );      for RES_ATTRS'SIZE use 8;

		--  RESOURCE FILE ATTRIBUTES

  type RES_FILE_ATTR		is ( MAP_CHANGED, MAP_COMPACT, MAP_READ_ONLY, ROM_FILE );
  type RES_FILE_ATTRS		is array( RES_FILE_ATTR ) of BOOLEAN;
					pragma PACK( RES_FILE_ATTRS ); for RES_FILE_ATTRS'SIZE use 8;

  subtype RES_IDX			is SHORT range 1..SHORT'LAST;

                    --  LOT 6J : LES EXCEPTIONS DE RESOURCES (LES CODES DE ResError, INSIDE MACINTOSH I-138). UNE OPERATION REFUSEE NE CHANGE RIEN

  RES_NOT_FOUND			: exception;							--| resNotFound : LA POIGNEE DONNEE N'EST PAS UNE RESSOURCE
  RES_F_NOT_FOUND			: exception;							--| resFNotFound : LE FICHIER DONNE N'EST PAS UN FICHIER DE RESSOURCES OUVERT PAR LE PROGRAMME
  ADD_RES_FAILED			: exception;							--| addResFailed : ADD_RESOURCE REFUSE (POIGNEE NULLE, VIDE OU DEJA RESSOURCE ; FICHIER COURANT "ROM" OU EN LECTURE SEULE)
  RMV_RES_FAILED			: exception;							--| rmvResFailed : RMVE_RESOURCE REFUSE ("ROM", FICHIER EN LECTURE SEULE, RESSOURCE PROTEGEE)
  RES_ATTR_ERR			: exception;							--| resAttrErr : UN ATTRIBUT INTERDIT L'OPERATION

		--  INITIALIZATION

  function  INIT_RESOURCES							return SHORT;
  procedure RSRC_ZONE_INIT;										--| LOT 6K (RsrcZoneInit, I-114) : MET A JOUR ET FERME TOUS LES
												--| FICHIERS DE RESSOURCES DU PROGRAMME ; LA "ROM" RESTE

		--  OPENING AND CLOSING RESOURCE FILES

  procedure CREATE_RES_FILE		( FILE_NAME :STRING; IN_FOLDER :FOLDER := NO_FOLDER );
  procedure OPEN_RES_FILE		( FILE :in out FILE_TYPE; FILE_NAME :STRING; IN_FOLDER :FOLDER := NO_FOLDER );
  procedure CLOSE_RES_FILE		( FILE :in out FILE_TYPE );

		--  SETTING THE CURRENT RESOURCE FILE

  function  CUR_RES_FILE							return FILE_TYPE;
  function  HOME_RES_FILE		( THE_RESOURCE :HDL )			return FILE_TYPE;
  procedure USE_RES_FILE		( FILE :FILE_TYPE );

		--  GETTING RESOURCE TYPES

  function  COUNT_TYPES							return SHORT;
  procedure GET_IND_TYPE		( THE_TYPE :out RES_TYPE; INDEX :SHORT );

		--  GETTING AND DISPOSING OF RESOURCES

  procedure SET_RES_LOAD		( LOAD :BOOLEAN );
  function  COUNT_RESOURCES		( THE_TYPE :RES_TYPE )			return SHORT;
 
  function  GET_RESOURCE		( THE_TYPE :RES_TYPE; THE_ID :SHORT )		return HDL;
  function  GET_IND_RESOURCE		( THE_TYPE :RES_TYPE; INDEX :RES_IDX )		return HDL;
  function  GET_NAMED_RESOURCE	( THE_TYPE :RES_TYPE; NAME :STRING )		return HDL;
 
  procedure LOAD_RESOURCE		( THE_RESOURCE :HDL );
  procedure RELEASE_RESOURCE		( THE_RESOURCE :HDL );
  procedure DETACH_RESOURCE		( THE_RESOURCE :HDL );

		--  GETTING RESOURCE INFORMATION

  function  UNIQUE_ID		( THE_TYPE :RES_TYPE )			return SHORT;
  procedure GET_RES_INFO		( THE_RESOURCE :HDL;
 				  THE_ID :out SHORT; THE_TYPE :out RES_TYPE; NAME :out STRING );
  function  GET_RES_ATTRS		( THE_RESOURCE :HDL )			return RES_ATTRS;
  function  SIZE_RESOURCE		( THE_RESOURCE :HDL )			return NATURAL_LONG;

		--  MODIFYING RESOURCES

  procedure SET_RES_INFO		( THE_RESOURCE :HDL; THE_ID :SHORT; NAME :STRING );
  procedure SET_RES_ATTRS		( THE_RESOURCE :HDL; ATTRS :RES_ATTRS );
  procedure CHANGED_RESOURCE		( THE_RESOURCE :HDL );
  procedure ADD_RESOURCE		( THE_DATA :HDL; THE_TYPE :RES_TYPE; THE_ID :SHORT; NAME :STRING );
  procedure RMVE_RESOURCE		( THE_RESOURCE :HDL );
  procedure UPDATE_RES_FILE		( FILE :in out FILE_TYPE );
  procedure WRITE_RESOURCE		( THE_RESOURCE :HDL );
  procedure SET_RES_PURGE		( INSTALL :BOOLEAN );

		--  ADVANCED ROUTINES

  function  GET_RES_FILE_ATTRS	( FILE :FILE_TYPE )				return RES_FILE_ATTRS;
  procedure SET_RES_FILE_ATTRS	( FILE :in out FILE_TYPE; ATTRS :RES_FILE_ATTRS );
 

  type RESOURCES_GLOBS		is private;
  DEFAULT_RES_GLOBS			: constant RESOURCES_GLOBS;

------------------------------------------------------------------------------------------------------------------------
										pragma PAGE;
private
--......................................................................................................................

--				RESOURCES		PRIVATE

--......................................................................................................................

--  LA CARTOGRAPHIE D'UN FICHIER RESSOURCE CONTIENT UNE TABLE D'ELEMENTS MAP_ELT DE GENRE RES_TYP OU RES_REF

  type MAP_ELT_TYP			is ( RES_TYP, RES_REF );

  type BITS24			is range 0..2**24-1;	for BITS24'SIZE use 24;

  type MAP_ELT ( ELT_TYP :MAP_ELT_TYP := RES_REF ) is record
				  case ELT_TYP is
				  when RES_TYP	=>						--| SI C'EST UNE REFERENCE DE TYPE DE RESSOURCE
				    R_TYP		: RES_TYPE;					--| L'INDICATION DU TYPE (4 CARACTERES)
				    I_FIRST_REF	: RES_IDX;					--| L'INDICE (DANS LA TABLE RES_TYP/RES_REF) DE LA PREMIERE REF DE CE TYPE
				    I_LAST_REF	: RES_IDX;					--| L'INDICE DE LA DERNIERE REF DE CE TYPE
				  when RES_REF	=>						--| SI C'EST UNE REFERENCE DE RESSOURCE
				    ID		: SHORT;						--| L'ID DE LA RESSOURCE
                                            OFS_IN_NAME	: LONG;						--| LOT 6J : LE RANG, DANS LE BLOC DES NOMS, DE L'OCTET DE LONGUEUR DU NOM (A PARTIR DE 0) ; -1 SANS NOM
				    ATTRS		: RES_ATTRS;					--| ATTRIBUTS DE LA RESSOURCE REFERENCEE
				    OFS_IN_DATA	: BITS24;						--| DECALAGE DE LA DONNEE DANS LE FICHIER DE DONNEES (EN OCTETS DU DEBUT DES DONNEES)	
				    H		: MEMORY.HDL;					--| EMPLACEMENT POUR LA POIGNEE LORS DU CHARGEMENT DE LA RESSOURCE
				  end case;	
				end record;

  type MAP_ELTS_ARRAY		is array( SHORT range <> ) of MAP_ELT;

		--  EN DEBUT DE FICHIER RESSOURCE SE TROUVE UN ENTETE

  type RES_FILE_HEADER		is record
				  IDX_DATA	: LONG;						--| INDEX EN OCTETS DE LA PREMIERE DONNEE RESSOURCE
				  IDX_MAP		: LONG;						--| INDEX FICHIER DE LA CARTOGRAPHIE
				  MAP_LAST	: SHORT;						--| PERMET DE RELIRE LE MAPS.OBJET
                                          NAMES_LENGTH	: LONG;						--| LOT 6J : LES OCTETS DU BLOC DES NOMS DANS LE FICHIER, A LA SUITE DE LA CARTE
				end record;

		--  LA CARTOGRAPHIE COMMENCE PAR UN ENTETE

  type MAP_HEADER			is record
				  RH_COPY		: RES_FILE_HEADER;					--| UNE COPIE DE CELUI EN TETE DE FICHIER
				  R_FILE		: FILE_TYPE;					--| LE FILE_TYPE LIMITED NE PASSERAIT PAS ICI
				  RF_ATTRS	: RES_FILE_ATTRS	:= (others=> FALSE);		--| ATTRIBUTS DU FICHIER RESSOURCES
				  FIRST_RES_REF	: SHORT;						--| INDICE MAP_ELTS DU PREMIER RES_REF (APRES LES RES_TYP NORMALEMENT)
                                          NAMES		: MEMORY.HDL;					--| LOT 6J : LE BLOC DES NOMS, DES CHAINES DE STYLE PASCAL A LA SUITE (NULL S'IL EST VIDE)
                                          NAMES_SIZE	: LONG;						--| LOT 6J : SES OCTETS
				end record;

  package MAPS			is new MEMORY.TABLES( MAP_HEADER, MAP_ELT, RES_IDX );

  subtype MAP			is MAPS.OBJET;							--| LE SCHEMA DE LA CARTOGRAPHIE AU COMPLET EST DONNE PAR UN MAPS.OBJET
  subtype A_RES_MAP			is MAPS.HDL;

  type RESOURCES_GLOBS		is record								--| BLOC DE VARIABLES GLOBALES POUR LA GESTION DE RESSOURCES PAR UN PROG
				  TOP_MAP		: MAPS.HDL;					--| PLUS RECENT FOURRE-TOUT OUVERT
				  CUR_MAP		: MAPS.HDL;					--| FOURRE-TOUT COURANT CHOISI
				  PROG_MAP	: MAPS.HDL;					--| FOURRE-TOUT DU PROGRAMME  (LE PREMIER EN PRINCIPE) 
				  RES_LOAD	: BOOLEAN;
				end record;

  ROM_MAP_HDL			: MAPS.HDL	:= MAPS.NEW_HANDLE( 36 );				--| A MODIFIER LE NOMBRE SI L'ON AJOUTE DES RESSOURCES !

  DEFAULT_RES_GLOBS			: constant RESOURCES_GLOBS	:= (ROM_MAP_HDL, ROM_MAP_HDL, null, TRUE);

--======================================================================================================================
end				RESOURCES;					pragma PAGE;
--======================================================================================================================

			package		DISK_INIT

--======================================================================================================================
is

use  TYPES, DRAW, DEVICES, FILES;

  procedure DI_LOAD;
  procedure DI_UNLOAD;
  procedure DI_BADMOUNT		( WHERE :POINT; P :PERIPHERAL );
  procedure DI_FORMAT		( P :PERIPHERAL );
  procedure DI_VERIFY		( P :PERIPHERAL );
  procedure DI_ZERO			( P :PERIPHERAL; VOL_NAME :STRING  );


end	DISK_INIT;
	---------								pragma PAGE;
--======================================================================================================================

			package              STANDARD_FILE

--======================================================================================================================
is
  use  SYSTEM, TYPES, DRAW;

  type SF_REPLY		is record								--| LOT 5D : LA REPONSE MODERNISEE, COMME APP_FILE : LE
			  GOOD		: BOOLEAN;						--| DOSSIER TIENT LIEU DE VOLUME ET DE REPERTOIRE.
			  REPLACING	: BOOLEAN;						--| GOOD : FAUX SI ANNULE. REPLACING (SF_PUT_FILE) : LE
			  F_FOLDER	: FILES.FOLDER;						--| NOM DESIGNE UN FICHIER EXISTANT, QUE L'UTILISATEUR A
			  F_TYPE	: OS_TYPE;						--| ACCEPTE DE REMPLACER (F_TYPE EST ALORS LE SIEN ;
			  F_NAME	: FILNAM;						--| SINON DES BLANCS)
			end record;

  type SF_TYPE_LIST		is array ( 0 .. 3 ) of OS_TYPE;					--| NUM_TYPES < 0 : TOUS LES TYPES

  OPEN_ITEM			: constant DIALOGS.ITEM_NUM	:= 1;				--| LES ITEMS DES DIALOGUES -4 (OUVRIR) ET -5
  CANCEL_ITEM			: constant DIALOGS.ITEM_NUM	:= 2;				--| (ENREGISTRER) ; UN DIALOGUE PROPRE (SFP_, DLG_ID)
  PATH_ITEM			: constant DIALOGS.ITEM_NUM	:= 3;				--| LES REPREND AUX MEMES NUMEROS ET PEUT EN AJOUTER
  FOLDERS_ITEM		: constant DIALOGS.ITEM_NUM	:= 4;				--| APRES. OPEN_ITEM ENREGISTRE DANS SF_PUT_FILE
  FILES_ITEM			: constant DIALOGS.ITEM_NUM	:= 5;
  DESKTOP_ITEM		: constant DIALOGS.ITEM_NUM	:= 6;
  EJECT_ITEM			: constant DIALOGS.ITEM_NUM	:= 7;				--| LOT 5E : EJECTER (PAR LE BUREAU)
  PROMPT_ITEM			: constant DIALOGS.ITEM_NUM	:= 8;				--| SF_PUT_FILE SEULEMENT
  NAME_ITEM			: constant DIALOGS.ITEM_NUM	:= 9;

  procedure SF_PUT_FILE	( WHERE :POINT; PROMPT :STRING; ORIG_NAME :STRING; DLG_HOOK :ADDRESS; REPLY :out SF_REPLY );
  procedure SFP_PUT_FILE	( WHERE :POINT; PROMPT :STRING; ORIG_NAME :STRING; DLG_HOOK :ADDRESS; REPLY :out SF_REPLY;
			  DLG_ID :SHORT; FILTER_PROC :ADDRESS );
  procedure SF_GET_FILE	( WHERE :POINT; PROMPT :STRING; FILE_FILTER :ADDRESS; NUM_TYPES :SHORT;
 			  TYPE_LIST :SF_TYPE_LIST; DLG_HOOK :ADDRESS;
 			  REPLY :out SF_REPLY );
  procedure SFP_GET_FILE	( WHERE :POINT; PROMPT :STRING; FILE_FILTER :ADDRESS; NUM_TYPES :SHORT;
 			  TYPE_LIST :SF_TYPE_LIST; DLG_HOOK :ADDRESS;
 			  REPLY :out SF_REPLY; DLG_ID :SHORT; FILTER_PROC :ADDRESS );

		-- WHERE : COIN HAUT GAUCHE DU DIALOGUE (COORDONNEES GLOBALES), (0,0) : PLACE DU MODELE. PROMPT : L'INVITE DE
		-- SF_PUT_FILE (IGNOREE PAR SF_GET_FILE, COMME SUR LE MACINTOSH). ORIG_NAME : LE NOM PROPOSE. NULL_ADDRESS
		-- POUR LES PROCEDURES FACULTATIVES. DLG_ID 0 : LE DIALOGUE STANDARD. LE DOSSIER DE DEPART EST LE DOSSIER
		-- COURANT DU PROGRAMME (CELUI DE SON FICHIER APPL AU LANCEMENT) ; UNE REPONSE GOOD LE REMPLACE.

		-- DLG_HOOK FUNCTION : APPELEE APRES CHAQUE ITEM RENDU PAR MODAL_DIALOG ; ELLE REND L'ITEM A TRAITER

  -- FUNCTION  MY_DLG	( ITEM :DIALOGS.ITEM_NUM; THE_DIALOG :DIALOGS.DIALOG )	RETURN DIALOGS.ITEM_NUM;

		-- FILE_FILTER FUNCTION : VRAI POUR MONTRER LE FICHIER (APRES LE FILTRE DES TYPES)

  -- FUNCTION  MY_FILE_FILTER	( NAME :FILNAM; INFO :FILES.FINFO; FOLDER :FILES.FOLDER )	RETURN BOOLEAN;

		-- FILTER_PROC (SFP_) : APPELE AVANT LE FILTRE DU DIALOGUE, MEME PROFIL QUE CELUI DE MODAL_DIALOG

  -- PROCEDURE MY_FILTER	( D :DIALOGS.DIALOG; EVT :EVENTS.EVENT_RECORD; ITEM_HIT :out DIALOGS.ITEM_ID;
  --			  GOT :out BOOLEAN );


end	STANDARD_FILE;								pragma PAGE;
	-------------

--======================================================================================================================

			package		SEGMENT_LOADER

--======================================================================================================================
is
  use TYPES, FILES;

  type LAUNCH_RESULT		is ( NORMAL_EXIT,							--| FIN NORMALE OU PAR EXIT_TO_SHELL
				     LOAD_FAILED,							--| FICHIER APPL OU CODE ILLISIBLE (RAISON DANS LA CONSOLE)
				     NOT_ENOUGH_MEMORY,						--| PAS DE ZONE POUR LE PROGRAMME
				     CONSTRAINT_ERROR_RAISED, PROGRAM_ERROR_RAISED,			--| ARRETE SUR UNE EXCEPTION NON TRAITEE
				     STORAGE_ERROR_RAISED, TASKING_ERROR_RAISED, OTHER_EXCEPTION_RAISED );

  type APP_MESSAGE		is ( APP_OPEN, APP_PRINT );							--| CE QUE LE BUREAU DEMANDE DE FAIRE DES DOCUMENTS
  type APP_FILE		is record									--| UN DOCUMENT TRANSMIS AU PROGRAMME (INSIDE MACINTOSH :
				  F_FOLDER		: FOLDER;					--| APPFILE ; LE DOSSIER TIENT LIEU DE VREFNUM)
				  F_TYPE		: OS_TYPE;
				  F_NAME		: FILNAM;
				end record;
  type APP_FILE_LIST		is array ( POSITIVE range <> ) of APP_FILE;

  SIZE_RES_TYPE		: constant RES_TYPE	:= ( 'S', 'I', 'Z', 'E' );					--| LA RESSOURCE DE TAILLE D'UN PROGRAMME, DANS SA PARTIE
  SIZE_RES_ID			: constant SHORT		:= -1;					--| RESSOURCES ("#NOM")
  type SIZE_RES		is record
				  FLAGS			: SHORT;
				  PREFERRED_SIZE	: LONG;						--| TAILLE DE ZONE SOUHAITEE, EN OCTETS
				  MINIMUM_SIZE		: LONG;					--| TAILLE EN DESSOUS DE LAQUELLE IL NE SE LANCE PAS
				end record;
  DEFAULT_APP_MEMORY		: constant LONG		:= 384 * 1024;				--| SANS RESSOURCE DE TAILLE

  BNDL_RES_TYPE		: constant RES_TYPE	:= ( 'B', 'N', 'D', 'L' );				--| LA LIASSE (BUNDLE) D'UN PROGRAMME, DANS SA PARTIE
  BNDL_RES_ID			: constant SHORT		:= 128;					--| RESSOURCES : SA SIGNATURE (SON CREATEUR) ET, POUR
  MAX_FREFS			: constant		:= 8;					--| CHAQUE TYPE DE FICHIER, L'ICONE ('ICON' DU MEME
  type FREF			is record								--| FICHIER) QUE LE BUREAU MONTRE ; 'APPL' POUR LE
				  F_TYPE		: OS_TYPE;					--| PROGRAMME LUI-MEME (LOT 4C). INSIDE MACINTOSH III-10
				  ICON_ID		: SHORT;					--| SEPARE 'BNDL' ET 'FREF' ; ILS SONT REUNIS ICI
				end record;
  type FREF_LIST		is array ( 1 .. MAX_FREFS ) of FREF;
  type BNDL_RES			is record
				  SIGNATURE		: OS_TYPE;
				  NB_FREFS		: SHORT;
				  FREFS			: FREF_LIST;
				end record;

  function  LAUNCH		( NAME :STRING; FROM_FOLDER :FOLDER )		return LAUNCH_RESULT;		--| LANCE LE PROGRAMME DU FICHIER APPL NAME DANS SA TACHE, AVEC
												--| SA ZONE ET SES GLOBALES, ET LE MET AU PREMIER PLAN ; REVIENT
												--| AUSSITOT (LOT 5A, COMME LE _Launch DE MULTIFINDER) : NORMAL_EXIT
												--| VEUT DIRE LANCE ; UN PROGRAMME DEJA LANCE PASSE AU PREMIER PLAN.
												--| LOT 6K : NE LEVE PAS D'EXCEPTION (UN FICHIER ABSENT : LOAD_FAILED)
												--| ET, S'IL NE LANCE PAS, REND TOUT CE QU'IL A PRIS ET OUBLIE LES
												--| DOCUMENTS DE SET_APP_FILES
  procedure EXIT_TO_SHELL;										--| TERMINE LE PROGRAMME QUI L'APPELLE ; RETOUR AU BUREAU. LOT 6K :
												--| LA FIN EST ACQUISE MEME SI LE PROGRAMME ARRETE L'EXCEPTION QUI LE
												--| DEROULE (WHEN OTHERS) : SON PROCHAIN GET_NEXT_EVENT LA RELEVE.
												--| A SA FIN, QUELLE QU'ELLE SOIT, SES FENETRES SONT RETIREES, SES
												--| FICHIERS DE RESSOURCES MIS A JOUR ET FERMES, SES AUTRES FICHIERS
												--| FERMES

  procedure SET_APP_FILES	( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST );				--| LE BUREAU, AVANT LAUNCH : LES DOCUMENTS DU PROGRAMME
  procedure COUNT_APP_FILES	( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL );					--| LE PROGRAMME : SES DOCUMENTS (INSIDE MACINTOSH II-57)
  procedure GET_APP_FILES	( INDEX :POSITIVE; THE_FILE :out APP_FILE );
  procedure CLR_APP_FILES	( INDEX :POSITIVE );							--| DOCUMENT TRAITE : SON F_TYPE EST MIS A ZERO

  function  APP_MEMORY_SIZE	( NAME :STRING; FROM_FOLDER :FOLDER )		return LONG;			--| LA TAILLE DE ZONE QUE LAUNCH DONNERA AU PROGRAMME
  procedure SET_APP_MEMORY_SIZE	( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG );			--| L'ECRIT DANS SA RESSOURCE DE TAILLE (LOT 4C). LOT 6K : USE_ERROR
												--| SI LE PROGRAMME EST EN COURS (SA TAILLE NE CHANGE PAS TANT QU'IL
												--| TOURNE), NAME_ERROR SI LE FICHIER N'EXISTE PAS ; LES DEUX ROUTINES
												--| LAISSENT A L'APPELANT SON FICHIER DE RESSOURCES COURANT ET SES
												--| FICHIERS OUVERTS

  procedure SET_FRONT_PROGRAM	( T :NOYAU.TSK );							--| LOT 5A : LE PROGRAMME DE LA TACHE T (OU LE BUREAU)
												--| PASSE AU PREMIER PLAN : SES FENETRES DEVANT, LE MENU
												--| DES PROGRAMMES REFAIT
  procedure GET_EXITED		( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN );	--| LE BUREAU RELEVE UN PROGRAMME TERMINE : IL EST LIBERE
												--| (ZONE, BLOCS, BIBLIOTHEQUE) ; RESULT DIT COMMENT IL A FINI
  procedure CANCEL_SHUTDOWN;										--| LOT 5F : APPELEE SUR STOP_EVENT PAR UN PROGRAMME QUI
												--| NE SE TERMINE PAS (L'UTILISATEUR A ANNULE) : LE
												--| BUREAU RENONCE A ETEINDRE ; SANS EFFET HORS D'UN
												--| ETEINDRE


end	SEGMENT_LOADER;								pragma PAGE;
	--------------




--======================================================================================================================





				end		KALINDA;





--======================================================================================================================
