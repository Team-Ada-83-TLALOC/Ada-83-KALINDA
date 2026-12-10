--        Vincent MORIN                 Universite de Bretagne Occidentale                2018-2025 Licence CC BY-SA 4.0
--        1         2         3         4         5         6         7         8         9         10        11        12

with UNCHECKED_CONVERSION, SYSTEM;
with KALINDA, ASM_CODE, GLOBALES;
use  KALINDA;

separate( KALINDA.DIALOGS )
--======================================================================================================================
                    package body			IMPL			is

--======================================================================================================================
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

  function  MODAL_DIALOG		( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC )	return ITEM_ID;	--| (7)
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
  procedure SET_DIALOG_ICON		( THE_DIALOG :DIALOG; THE_ICON :TOOL_UTILS.ICON_HDL );			--| (33) LOT 6S


  DIALOGS_TOC		: constant DISPATCH.TOC ( 0..33 ) := (						--| TABLE DE SAUT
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
                              -- 32  A  33
                              RESET_ALRT_STAGE'ADDRESS,	SET_DIALOG_ICON'ADDRESS
                              );



--|---------------------------------------------------------------------------------------------------------------------
--|       LOT 6Q. LES REGLES DU MODULE.
--|
--|       UN DIALOGUE EST UN BLOC RELOGEABLE : SA FICHE (LA FENETRE, L'EDITEUR DU CHAMP DE SAISIE COURANT, LE NUMERO DE CE
--|       CHAMP, S'IL EST OUVERT, LE BOUTON PAR DEFAUT, L'ICONE ET LE CONTOUR D'UNE ALERTE) PUIS LA TABLE DE SES ITEMS
--|       (GENRE, ACTIF OU NON, BOITE, POIGNEE). LA POIGNEE D'UN ITEM EST SON CONTROLE (BUTTON, CHECK, RADIO,
--|       USER_CONTROL), SON TEXTE (STATIC_TEXT, EDIT_TEXT : UNE POIGNEE PAR ITEM, JAMAIS NULLE A LA CREATION), SON ICONE
--|       OU SON IMAGE (RESSOURCES), OU L'ADRESSE D'UNE VARIABLE QUI PORTE CELLE DE SA PROCEDURE (USER_ITEM). AUCUNE
--|       ROUTINE NE GARDE UN RENOMMAGE DE LA FICHE OU DE LA TABLE A TRAVERS UNE ALLOCATION : ELLES SONT RELUES PAR LA
--|       POIGNEE (LE BLOC BOUGEAIT SOUS LES RENOMMAGES DE NEW_DIALOG, DISPOSE_DIALOG, DIALOG_SELECT, DRAW_DIALOG...).
--|
--|       UN SEUL EDITEUR PAR DIALOGUE (TEXT_H) : IL NE SERT QU'AU CHAMP DE SAISIE COURANT (EDIT_FIELD), DONT IL PARTAGE
--|       LE TEXTE (SON H_TEXT EST LA POIGNEE DE L'ITEM) ET LA BOITE. EDIT_OPEN DIT QUE CET EDITEUR EST ACTIF (LA SELECTION
--|       OU LE TRAIT D'INSERTION SE VOIENT, LA FRAPPE Y VA). LES TEXTES FIXES ET LES AUTRES CHAMPS SONT TRACES PAR
--|       TEXT_BOX (L'EDITEUR UNIQUE CHANGEAIT DE TEXTE A CHAQUE TRACE, ET LE CHAMP PERDAIT SA SELECTION). UN ITEM CACHE
--|       (HIDE_D_ITEM) A SA BOITE DECALEE DE 16384 VERS LA DROITE.
--|
--|       CHAQUE PROGRAMME A SON ETAT (UN BLOC DE SA ZONE, CREE AU PREMIER BESOIN, DONT LA POIGNEE EST DANS SES GLOBALES) :
--|       LES QUATRE TEXTES DE PARAM_TEXT, LE STADE ET LE NUMERO DE SA DERNIERE ALERTE, SA PROCEDURE DE SON, LA POLICE DE
--|       SES DIALOGUES ET LA LISTE DE SES DIALOGUES (ILS ETAIENT COMMUNS A TOUS LES PROGRAMMES : L'ADRESSE DE LA
--|       PROCEDURE DE SON D'UN PROGRAMME FINI RESTAIT APPELEE).
--|
--|       UNE ROUTINE REND LE PORT COURANT ET LA DECOUPE DU PORT DU DIALOGUE COMME ELLE LES A TROUVES, SAUF NEW_DIALOG
--|       QUI LAISSE COURANT LE PORT DU DIALOGUE (COMME NEW_WINDOW). UN DIALOGUE NUL, UN ITEM HORS DE LA TABLE, UNE
--|       RESSOURCE ABSENTE NE FONT RIEN (C'ETAIT CONSTRAINT_ERROR).
--|---------------------------------------------------------------------------------------------------------------------

type TEXTES_PARAM is array ( 0 .. 3 ) of STR255;
type ETAT is record											--| L'ETAT DES DIALOGUES D'UN PROGRAMME
  PARAMS		        : TEXTES_PARAM;								--| LES ^0 A ^3 (PARAM_TEXT)
  STADE		        : SHORT;									--| LE STADE DE LA DERNIERE ALERTE, -1 AVANT
  ALERTE		        : SHORT;									--| SON NUMERO
  SON_FIXE	        : BOOLEAN;									--| ERROR_SOUND A ETE APPELEE
  SON		        : ADDRESS;									--| LA PROCEDURE DE SON (NULLE : LE SILENCE)
  POLICE		        : SHORT;									--| LA POLICE DES DIALOGUES (SET_DA_FONT)
  LISTE		        : DIALOG;									--| SES DIALOGUES, CHAINES PAR LE CHAMP NEXT
end record;
package ETATS is new MEMORY.HANDLES( ETAT );

LOIN		      : constant SHORT	      := 16384;						--| LE DECALAGE D'UN ITEM CACHE
LIEU_ICONE	      : constant RECT	      := ( ( H => 20, V => 10 ), ( H => 52, V => 42 ) );		--| L'ICONE D'UNE ALERTE
RECT_VIDE		      : constant RECT	      := ( ( H => 0, V => 0 ), ( H => 0, V => 0 ) );

function "=" ( A, B :TE_HDL ) return BOOLEAN renames TE_RECS."=";
function "=" ( A, B :RGN_HDL ) return BOOLEAN renames RGNS."=";
function "=" ( A, B :ICON_HDL ) return BOOLEAN renames ICNS."=";
function "=" ( A, B :DLOGS.HDL ) return BOOLEAN renames DLOGS."=";
function "=" ( A, B :ETATS.HDL ) return BOOLEAN renames ETATS."=";

function TO_STRING_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, STRING_HDL );
function TO_CONTROL is new UNCHECKED_CONVERSION( MEMORY.HDL, CONTROLS.CONTROL );
function TO_HDL is new UNCHECKED_CONVERSION( CONTROLS.CONTROL, MEMORY.HDL );
function TO_ICON_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, TOOL_UTILS.ICON_HDL );
function TO_DLOG_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, DLOGS.HDL );
function TO_WINDOW is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

--|---------------------------------------------------------------------------------------------------------------------
--|       L'ETAT DU PROGRAMME
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION ETAT_LU
function ETAT_LU return ETATS.HDL is									--| L'ETAT DU PROGRAMME COURANT, NUL S'IL N'A
begin												--| ENCORE RIEN DEMANDE
  return ETATS.TO_HDL( GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.DIALOGUES );
end ETAT_LU;

--|       FUNCTION ETAT_DU_PROGRAMME
function ETAT_DU_PROGRAMME return ETATS.HDL is								--| LE MEME, CREE AU BESOIN (UNE ALLOCATION : LES
  E		        : ETATS.HDL		        := ETAT_LU;						--| BLOCS PEUVENT BOUGER)
begin
  if E = null then
    E := ETATS.NEW_HANDLE;
    E.all.all.O := ( PARAMS => ( others => ( 0, ( others => ' ' ) ) ), STADE => -1, ALERTE => SHORT'FIRST, SON_FIXE => FALSE,
      SON => NULL_ADDRESS, POLICE => FONTS.STANDARD_FONT'POS( FONTS.SYSTEM_FONT ), LISTE => null );
    GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.DIALOGUES := ETATS.TO_HDL( E );
  end if;
  return E;
end ETAT_DU_PROGRAMME;

--|       PROCEDURE STD_SOUND_PROC
procedure STD_SOUND_PROC ( SOUND_NO :SHORT ) is								--| LE SON STANDARD : AUTANT DE BIPS QUE LE
begin												--| NUMERO (0 A 3)
  for N in 1 .. SOUND_NO loop
    exit when N > 3;
    ASM_CODE.BIP( FREQ => 700, MSEC => 400 );
    ASM_CODE.WAIT( 300 );
  end loop;
end STD_SOUND_PROC;

--|       PROCEDURE SONNE
procedure SONNE ( SOUND_NO :SHORT ) is									--| LA PROCEDURE DE SON DU PROGRAMME ; APRES
  E		        : constant ETATS.HDL	        := ETAT_LU;						--| ERROR_SOUND( NULL_ADDRESS ), LE SILENCE
  ADR		        : ADDRESS;									--| (INSIDE MACINTOSH ; C'ETAIT UN SAUT A
begin												--| L'ADRESSE NULLE)
  if E = null or else not E.all.all.O.SON_FIXE then
    STD_SOUND_PROC( SOUND_NO );
    return;
  end if;
  ADR := E.all.all.O.SON;
  if ADR /= NULL_ADDRESS then
    declare
      procedure MY_SOUND ( SOUND_NO :SHORT );
      pragma INTERFACE( ADA, MY_SOUND );
      for MY_SOUND use at ADR;
    begin
      MY_SOUND( SOUND_NO );
    end;
  end if;
end SONNE;

--|---------------------------------------------------------------------------------------------------------------------
--|       INITIALIZATION
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE ERROR_SOUND
procedure ERROR_SOUND ( SOUND_PROC :ADDRESS ) is								--| LA PROCEDURE DE SON DU PROGRAMME ; NULLE : LE
  E		        : constant ETATS.HDL	        := ETAT_DU_PROGRAMME;					--| SILENCE
begin
  E.all.all.O.SON_FIXE := TRUE;
  E.all.all.O.SON := SOUND_PROC;
end ERROR_SOUND;

--|       PROCEDURE SET_DA_FONT
procedure SET_DA_FONT ( FONT_NUM :SHORT ) is								--| LA POLICE DES DIALOGUES CREES ENSUITE PAR LE
  E		        : constant ETATS.HDL	        := ETAT_DU_PROGRAMME;					--| PROGRAMME
begin
  E.all.all.O.POLICE := FONT_NUM;
end SET_DA_FONT;

--|---------------------------------------------------------------------------------------------------------------------
--|       LES ITEMS ET LES TEXTES
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION NOMBRE
function NOMBRE ( D :DIALOG ) return ITEM_ID is								--| LE NOMBRE D'ITEMS (0 POUR UN DIALOGUE NUL)
begin
  if D = null then return 0; end if;
  return ITEM_ID( D.all.all.T'LENGTH );
end NOMBRE;

--|       FUNCTION VALIDE
function VALIDE ( D :DIALOG; N :ITEM_ID ) return BOOLEAN is							--| N EST UN ITEM DU DIALOGUE
begin
  return N >= 1 and then N <= NOMBRE( D );
end VALIDE;

--|       FUNCTION CACHE
function CACHE ( B :RECT ) return BOOLEAN is								--| LA BOITE D'UN ITEM CACHE
begin
  return B.TOP_LEFT.H >= LOIN / 2;
end CACHE;

--|       FUNCTION EST_CONTROLE
function EST_CONTROLE ( K :ITEM_TYPE ) return BOOLEAN is
begin
  return K = BUTTON or K = CHECK or K = RADIO or K = USER_CONTROL;
end EST_CONTROLE;

--|       PROCEDURE CHAINE_DE
procedure CHAINE_DE ( LISTE :SHORT; INDEX :SHORT; S :in out STR255 ) is					--| LA CHAINE INDEX DE LA STR# LISTE ; VIDE SI LA
  H		        : constant STRING_HDL	        := TO_STRING_HDL( RESOURCES.GET_RESOURCE( ( 'S', 'T', 'R', '#' ), LISTE ) );	--| LISTE MANQUE OU SI L'INDICE EN SORT
  FIN		        : NATURAL;									--| (GET_IND_STRING DEREFERENCAIT UNE POIGNEE
  IC		        : NATURAL		        := 1;						--| NULLE, OU LISAIT AU-DELA DE LA LISTE)
  L		        : NATURAL;
begin
  S.LEN := 0;
  if H = null or INDEX < 1 then return; end if;
  FIN := H.all.all.E;
  if FIN > H.all.all.T'LAST then FIN := H.all.all.T'LAST; end if;
  for N in 2 .. INDEX loop
    if IC > FIN then return; end if;
    IC := IC + CHAR'POS( H.all.all.T( IC ) ) + 1;
  end loop;
  if IC > FIN then return; end if;
  L := CHAR'POS( H.all.all.T( IC ) );
  if IC + L > FIN then L := FIN - IC; end if;
  S.LEN := UBYTE( L );
  S.S( 1 .. L ) := STRING( H.all.all.T( IC + 1 .. IC + L ) );
end CHAINE_DE;

--|       FUNCTION NOUVEAU_TEXTE
function NOUVEAU_TEXTE ( S :STRING ) return STRING_HDL is							--| UNE POIGNEE DE TEXTE, JAMAIS NULLE (NEW_STRING
  H		        : STRING_HDL;								--| REND NUL POUR UNE CHAINE VIDE)
begin
  if S'LENGTH < 8 then H := STRS.NEW_HANDLE( 8 ); else H := STRS.NEW_HANDLE( S'LENGTH ); end if;
  H.all.all.E := S'LENGTH;
  H.all.all.T( 1 .. S'LENGTH ) := STRS.TABLE_ELEMENTS( S );
  return H;
end NOUVEAU_TEXTE;

--|       PROCEDURE POSE_TEXTE
procedure POSE_TEXTE ( H :STRING_HDL; S :STRING ) is							--| LE TEXTE DE LA POIGNEE DEVIENT S (SET_STRING
begin												--| ECRIVAIT AUX INDICES DE S, PAS A PARTIR DE 1)
  if STRS.GET_HANDLE_SIZE( H ) < S'LENGTH then STRS.SET_HANDLE_SIZE( H, S'LENGTH ); end if;
  H.all.all.E := S'LENGTH;
  H.all.all.T( 1 .. S'LENGTH ) := STRS.TABLE_ELEMENTS( S );
end POSE_TEXTE;

--|       FUNCTION TEXTE_DE
function TEXTE_DE ( H :STRING_HDL ) return STRING is							--| UNE COPIE DU TEXTE
  L		        : NATURAL;
begin
  if H = null then return ""; end if;
  L := H.all.all.E;
  if L > H.all.all.T'LENGTH then L := H.all.all.T'LENGTH; end if;
  return STRING( H.all.all.T( 1 .. L ) );
end TEXTE_DE;

--|       FUNCTION SUBSTITUE
function SUBSTITUE ( S :STRING ) return STRING is								--| LOT 6Q : LES ^0 A ^3 REMPLACES PAR LES TEXTES
  E		        : constant ETATS.HDL	        := ETAT_LU;						--| DE PARAM_TEXT, TOUTES LES OCCURRENCES, EN UNE
  P		        : TEXTES_PARAM;								--| PASSE (UN PARAMETRE N'EST PAS RELU). ILS LE
  T		        : constant STRING( 1 .. S'LENGTH ) := S;						--| SONT AU TRACE (INSIDE MACINTOSH) : ILS
  N		        : NATURAL		        := 0;						--| L'ETAIENT UNE FOIS, A LA CREATION DU DIALOGUE,
  I		        : NATURAL		        := 1;						--| ET SEULE LA PREMIERE OCCURRENCE

  function PARAM_EN ( I :NATURAL ) return BOOLEAN is							--| "^" SUIVI DE 0 A 3 EN T( I )
  begin
    return T( I ) = '^' and then I < T'LAST and then T( I + 1 ) in '0' .. '3';
  end PARAM_EN;

  function RANG ( I :NATURAL ) return NATURAL is
  begin
    return CHARACTER'POS( T( I + 1 ) ) - CHARACTER'POS( '0' );
  end RANG;

begin
  if E = null then return S; end if;
  P := E.all.all.O.PARAMS;
  while I <= T'LAST loop										--| LA LONGUEUR D'ABORD
    if PARAM_EN( I ) then
      N := N + NATURAL( P( RANG( I ) ).LEN ); I := I + 2;
    else
      N := N + 1; I := I + 1;
    end if;
  end loop;
  declare
    R			: STRING( 1 .. N );
    K			: NATURAL			:= 0;
    L			: NATURAL;
  begin
    I := 1;
    while I <= T'LAST loop
      if PARAM_EN( I ) then
        L := NATURAL( P( RANG( I ) ).LEN );
        R( K + 1 .. K + L ) := P( RANG( I ) ).S( 1 .. L );
        K := K + L; I := I + 2;
      else
        K := K + 1; R( K ) := T( I ); I := I + 1;
      end if;
    end loop;
    return R;
  end;
end SUBSTITUE;

--|---------------------------------------------------------------------------------------------------------------------
--|       LE CHAMP DE SAISIE COURANT
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE CHARGE_CHAMP
procedure CHARGE_CHAMP ( D :DIALOG; N :ITEM_NUM; TOUT :BOOLEAN ) is						--| L'EDITEUR (CREE AU BESOIN, DANS LE PORT DU
  IT		        : constant ITEM_RECORD        := D.all.all.T( N );					--| DIALOGUE, QUI EST COURANT) PREND LE TEXTE ET LA
  TEH		        : TE_HDL		        := D.all.all.E.TEXT_H;				--| BOITE DU CHAMP N, QUI DEVIENT COURANT ; TOUT :
  VIDE		        : STRING_HDL	        := null;						--| TOUT SON TEXTE EST SELECTIONNE, SINON LE POINT
begin												--| D'INSERTION EST A LA FIN
  if TEH = null then
    TEH := TE_NEW( IT.BOUNDS, IT.BOUNDS );
    VIDE := TE_GET_TEXT( TEH );									--| LA POIGNEE DE TEXTE DE TE_NEW SERA RENDUE
  end if;												--| (ELLE ETAIT PERDUE)
  TEH.all.all.E.DEST_RECT := IT.BOUNDS;
  TEH.all.all.E.VIEW_RECT := IT.BOUNDS;
  TEH.all.all.E.CLICK_LOC := -1;									--| PAS DE CLIC PRECEDENT DANS CE CHAMP (UN CLIC
  TE_SET_TEXT( TO_STRING_HDL( IT.H ), TEH );								--| SUIVANT VITE CELUI D'UN AUTRE CHAMP ETAIT DOUBLE)
  if VIDE /= null and then VIDE /= TE_GET_TEXT( TEH ) then STRS.DISPOS_HANDLE( VIDE ); end if;
  if TOUT then TE_SET_SELECT( 0, TEH.all.all.E.TE_LENGTH, TEH ); end if;
  D.all.all.T( N ).H := STRS.TO_HDL( TE_GET_TEXT( TEH ) );							--| (UN ITEM SANS TEXTE REPREND CELUI DE L'EDITEUR)
  D.all.all.E.TEXT_H := TEH;
  D.all.all.E.EDIT_FIELD := N;
end CHARGE_CHAMP;

--|       PROCEDURE CHAMP_COURANT
procedure CHAMP_COURANT ( D :DIALOG; N :ITEM_ID; ACTIF :BOOLEAN; TOUT :BOOLEAN := TRUE ) is			--| LE CHAMP COURANT DEVIENT N (0 : AUCUN) :
  TEH		        : constant TE_HDL	        := D.all.all.E.TEXT_H;				--| L'ANCIEN EST ETEINT, N EST CHARGE ET, SI ACTIF,
begin												--| OUVERT. LE PORT DU DIALOGUE EST COURANT
  if TEH /= null then TE_DEACTIVATE( TEH ); end if;
  D.all.all.E.EDIT_FIELD := N;
  D.all.all.E.EDIT_OPEN := FALSE;
  if N = 0 then return; end if;
  CHARGE_CHAMP( D, N, TOUT );
  if ACTIF then
    TE_ACTIVATE( D.all.all.E.TEXT_H );
    D.all.all.E.EDIT_OPEN := TRUE;
  end if;
end CHAMP_COURANT;

--|       FUNCTION CHAMP_SUIVANT
function CHAMP_SUIVANT ( D :DIALOG; APRES :ITEM_ID ) return ITEM_ID is					--| LE CHAMP DE SAISIE VISIBLE QUI SUIT APRES, EN
  NB		        : constant ITEM_ID	        := NOMBRE( D );					--| REVENANT AU DEBUT ; 0 S'IL N'Y EN A PAS D'AUTRE
  K		        : ITEM_ID		        := APRES;
begin
  for I in 1 .. NB loop
    K := K mod NB + 1;
    if K /= APRES and then D.all.all.T( K ).KIND = EDIT_TEXT and then not CACHE( D.all.all.T( K ).BOUNDS ) then return K; end if;
  end loop;
  return 0;
end CHAMP_SUIVANT;

--|---------------------------------------------------------------------------------------------------------------------
--|       CREATING AND DISPOSING OF DIALOGS
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE DISPOSE_DIALOG
procedure DISPOSE_DIALOG ( THE_DIALOG :in out DIALOG ) is							--| LE DIALOGUE EST RETIRE DE LA LISTE DU PROGRAMME ;
  E		        : constant ETATS.HDL	        := ETAT_LU;						--| SON EDITEUR, SA FENETRE (ET SES CONTROLES), LES
  D		        : DIALOG		        := THE_DIALOG;					--| TEXTES DE SES ITEMS STATIC_TEXT ET EDIT_TEXT ET
  P		        : DIALOG;									--| SON BLOC SONT RENDUS ; L'ARGUMENT REVIENT NUL.
  TEH		        : TE_HDL;									--| UN DIALOGUE NUL : RIEN. LOT 6Q : UN TEXTE N'EST
  W		        : WINDOW;									--| RENDU QU'UNE FOIS (DEUX ITEMS PEUVENT PARTAGER
  IT, AUTRE	        : ITEM_RECORD;								--| UNE POIGNEE) ; LES ICONES ET LES IMAGES SONT DES
  DEJA		        : BOOLEAN;									--| RESSOURCES, ELLES RESTENT
begin
  if D = null then return; end if;
  if E /= null then
    if E.all.all.O.LISTE = D then
      E.all.all.O.LISTE := D.all.all.NEXT;
    else
      P := E.all.all.O.LISTE;
      while P /= null loop
        if P.all.all.NEXT = D then
          P.all.all.NEXT := D.all.all.NEXT;
          exit;
        end if;
        P := P.all.all.NEXT;
      end loop;
    end if;
  end if;
  TEH := D.all.all.E.TEXT_H;
  if TEH /= null then TE_DISPOSE( TEH ); end if;								--| LE TEXTE DE L'EDITEUR EST CELUI D'UN ITEM
  W := D.all.all.E.WIN;
  if W /= NO_WINDOW then DISPOSE_WINDOW( W ); end if;
  for N in 1 .. NOMBRE( D ) loop
    IT := D.all.all.T( N );
    if ( IT.KIND = STATIC_TEXT or IT.KIND = EDIT_TEXT ) and then IT.H /= null then
      DEJA := FALSE;
      for K in 1 .. N - 1 loop
        AUTRE := D.all.all.T( K );
        if ( AUTRE.KIND = STATIC_TEXT or AUTRE.KIND = EDIT_TEXT ) and then AUTRE.H = IT.H then DEJA := TRUE; end if;
      end loop;
      if not DEJA then MEMORY.DISPOS_HANDLE( IT.H ); end if;
    end if;
  end loop;
  DIALOGS_HDLS.DISPOS_HANDLE( D );
  THE_DIALOG := null;
end DISPOSE_DIALOG;

--|       FUNCTION NEW_DIALOG
function NEW_DIALOG ( TEMPLATE :DLOGS.HDL; BEHIND :WINDOW := NO_WINDOW ) return DIALOG is				--| LE DIALOGUE DU MODELE : SA FENETRE (CADRE
  E		        : ETATS.HDL;								--| D'ALERTE SANS TITRE SI TITLE_IDX <= 0), SES
  D		        : DIALOG		        := null;						--| ITEMS, SES TEXTES (LES CHAINES DE LA LISTE
  W		        : WINDOW;									--| STRS_ID). LE PREMIER CHAMP DE SAISIE EST LE
  TM		        : DIALOG_TEMPLATE;								--| CHAMP COURANT, TOUT SELECTIONNE ; IL S'OUVRIRA
  IM		        : ITEM_TEMPLATE;								--| A L'ACTIVATION DE LA FENETRE. LE PORT DU
  NBI		        : ITEM_ID;									--| DIALOGUE DEVIENT COURANT, AVEC LA POLICE DES
  S		        : STR255;									--| DIALOGUES (LOT 6Q : ELLE ETAIT POSEE APRES LA
  H		        : MEMORY.HDL;								--| CREATION DE L'EDITEUR, QUI GARDAIT L'ANCIENNE).
  PREMIER		        : ITEM_ID		        := 0;						--| UN MODELE NUL : UN DIALOGUE NUL. LE MODELE ET LE
begin												--| DIALOGUE SONT RELUS PAR LEUR POIGNEE APRES
  if TEMPLATE = null then return null; end if;								--| CHAQUE ALLOCATION
  E := ETAT_DU_PROGRAMME;
  TM := TEMPLATE.all.all.E;
  NBI := ITEM_ID( TEMPLATE.all.all.T'LENGTH );
  D := DIALOGS_HDLS.NEW_HANDLE( NATURAL( NBI ) );
  D.all.all.E := ( WIN => NO_WINDOW, TEXT_H => null, EDIT_FIELD => 0, EDIT_OPEN => FALSE, A_DEF_ITEM => 1, ICONE => null,
    CONTOUR => FALSE );
  D.all.all.NEXT := null;
  for N in 1 .. NBI loop										--| UNE TABLE SAINE AVANT LA PREMIERE ALLOCATION
    D.all.all.T( N ) := ( KIND => USER_ITEM, ENABLED => FALSE, BOUNDS => RECT_VIDE, H => null );
  end loop;
  S.LEN := 0;
  if TM.TITLE_IDX > 0 then
    CHAINE_DE( TM.STRS_ID, TM.TITLE_IDX, S );
    W := NEW_WINDOW( TM.BOUNDS, S.S( 1 .. NATURAL( S.LEN ) ), TM.VISIBLE, TM.PROC_ID, BEHIND, TM.GO_AWAY, TM.REF_CON );
  else
    W := NEW_WINDOW( TM.BOUNDS, "", TM.VISIBLE, ALERT_FRAME, BEHIND, FALSE, TM.REF_CON );
  end if;
  if W = NO_WINDOW then
    DIALOGS_HDLS.DISPOS_HANDLE( D );
    return null;
  end if;
  D.all.all.E.WIN := W;
  WINDOWS.SET_W_KIND( W, DIALOG_KIND );
  SET_PORT( PORT_OF( W ) );
  TEXT_FONT( E.all.all.O.POLICE );
  for N in 1 .. NBI loop
    IM := TEMPLATE.all.all.T( N );
    H := null;
    case IM.KIND is
      when BUTTON | CHECK | RADIO =>
        CHAINE_DE( TM.STRS_ID, IM.ID, S );
        if IM.KIND = BUTTON then
          H := TO_HDL( NEW_CONTROL( W, IM.BOUNDS, S.S( 1 .. NATURAL( S.LEN ) ), PROC_ID => PUSH_BUTTON ) );
        elsif IM.KIND = CHECK then
          H := TO_HDL( NEW_CONTROL( W, IM.BOUNDS, S.S( 1 .. NATURAL( S.LEN ) ), PROC_ID => CHECK_BOX ) );
        else
          H := TO_HDL( NEW_CONTROL( W, IM.BOUNDS, S.S( 1 .. NATURAL( S.LEN ) ), PROC_ID => RADIO_BUTTON ) );
        end if;
      when USER_CONTROL =>
        H := TO_HDL( GET_NEW_CONTROL( IM.ID, W ) );
      when STATIC_TEXT | EDIT_TEXT =>
        CHAINE_DE( TM.STRS_ID, IM.ID, S );
        H := STRS.TO_HDL( NOUVEAU_TEXTE( S.S( 1 .. NATURAL( S.LEN ) ) ) );
        if IM.KIND = EDIT_TEXT and PREMIER = 0 then PREMIER := N; end if;
      when ICON_ITEM =>
        H := RESOURCES.GET_RESOURCE( ( 'I', 'C', 'O', 'N' ), IM.ID );
      when PICT_ITEM =>
        H := RESOURCES.GET_RESOURCE( ( 'P', 'I', 'C', 'T' ), IM.ID );
      when USER_ITEM =>
        H := RESOURCES.GET_RESOURCE( ( 'C', 'D', 'E', 'F' ), IM.ID );
    end case;
    D.all.all.T( N ) := ( KIND => IM.KIND, ENABLED => IM.ENABLED, BOUNDS => IM.BOUNDS, H => H );
  end loop;
  if PREMIER /= 0 then CHARGE_CHAMP( D, PREMIER, TOUT => TRUE ); end if;
  D.all.all.NEXT := E.all.all.O.LISTE;									--| DANS LA LISTE DU PROGRAMME (SET_I_TEXT Y
  E.all.all.O.LISTE := D;										--| RETROUVE LE DIALOGUE D'UN TEXTE)
  return D;
exception
  when others =>											--| LA PLACE MANQUE : CE QUI EST FAIT EST RENDU
    if D /= null then DISPOSE_DIALOG( D ); end if;
    raise;
end NEW_DIALOG;

--|       FUNCTION GET_NEW_DIALOG
function GET_NEW_DIALOG ( DIALOG_ID :SHORT; BEHIND :WINDOW := NO_WINDOW ) return DIALOG is			--| LE DIALOGUE DE LA RESSOURCE 'DLOG' ; ABSENTE :
  H		        : constant MEMORY.HDL	        := RESOURCES.GET_RESOURCE( ( 'D', 'L', 'O', 'G' ), DIALOG_ID );	--| UN DIALOGUE NUL. LE MODELE N'EST PAS PURGE
  ATTRS		        : HDL_ATTRS;								--| PENDANT LA CREATION
  D		        : DIALOG;
begin
  if H = null then return null; end if;
  ATTRS := H_GET_STATE( H );
  HNO_PURGE( H );
  D := NEW_DIALOG( TO_DLOG_HDL( H ), BEHIND );
  H_SET_STATE( H, ATTRS );
  return D;
exception
  when others =>
    H_SET_STATE( H, ATTRS );
    raise;
end GET_NEW_DIALOG;

--|       PROCEDURE COULD_DIALOG
procedure COULD_DIALOG ( DIALOG_ID :SHORT ) is								--| LE MODELE N'EST PLUS PURGEABLE ; ABSENT : RIEN
  H		        : constant MEMORY.HDL	        := RESOURCES.GET_RESOURCE( ( 'D', 'L', 'O', 'G' ), DIALOG_ID );
begin
  if H /= null then MEMORY.HNO_PURGE( H ); end if;
end COULD_DIALOG;

--|       PROCEDURE FREE_DIALOG
procedure FREE_DIALOG ( DIALOG_ID :SHORT ) is								--| LE MODELE REDEVIENT PURGEABLE ; ABSENT : RIEN
  H		        : constant MEMORY.HDL	        := RESOURCES.GET_RESOURCE( ( 'D', 'L', 'O', 'G' ), DIALOG_ID );
begin
  if H /= null then MEMORY.HPURGE( H ); end if;
end FREE_DIALOG;

--|---------------------------------------------------------------------------------------------------------------------
--|       LE TRACE
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE TRACE_ITEM
procedure TRACE_ITEM ( D :DIALOG; N :ITEM_NUM; DECOUPE :RGN_HDL ) is						--| L'ITEM N, DANS SA BOITE INTER DECOUPE (LE PORT
  IT		        : constant ITEM_RECORD        := D.all.all.T( N );					--| DU DIALOGUE EST COURANT ; SA DECOUPE EST
  R		        : RECT		        := IT.BOUNDS;					--| CHANGEE, L'APPELANT LA REMET). UN TEXTE FIXE :
  ZONE		        : RGN_HDL;									--| TEXT_BOX, LES ^0 A ^3 REMPLACES ; UN CHAMP DE
  ADR		        : ADDRESS;									--| SAISIE : SON CADRE A 3 POINTS DE LA BOITE, PUIS
begin												--| L'EDITEUR S'IL EST LE CHAMP COURANT (AVEC SA
  if CACHE( R ) or EST_CONTROLE( IT.KIND ) or IT.KIND = PICT_ITEM then return; end if;				--| SELECTION), SINON TEXT_BOX ; UNE ICONE ; UN
  if IT.KIND = EDIT_TEXT then INSET_RECT( R, ( H => -3, V => -3 ) ); end if;					--| ITEM UTILISATEUR : SA PROCEDURE. LES CONTROLES
  ZONE := NEW_RGN;											--| SONT TRACES PAR DRAW_CONTROLS ; UNE IMAGE NE
  RECT_RGN( ZONE, R );										--| L'EST PAS (PAS DE DRAW_PICTURE)
  SECT_RGN( DECOUPE, ZONE, ZONE );
  SET_CLIP( ZONE );
  DISPOSE_RGN( ZONE );
  case IT.KIND is
    when STATIC_TEXT =>
      TEXT_BOX( SUBSTITUE( TEXTE_DE( TO_STRING_HDL( IT.H ) ) ), IT.BOUNDS, LEFT_JUST );
    when EDIT_TEXT =>
      PEN_NORMAL;
      FRAME_RECT( R );
      if D.all.all.E.EDIT_FIELD = N and then D.all.all.E.TEXT_H /= null then
        TE_UPDATE( IT.BOUNDS, D.all.all.E.TEXT_H );
      else
        TEXT_BOX( TEXTE_DE( TO_STRING_HDL( IT.H ) ), IT.BOUNDS, LEFT_JUST );
      end if;
    when ICON_ITEM =>
      if IT.H /= null then PLOT_ICON( IT.BOUNDS, TO_ICON_HDL( IT.H ) ); end if;
    when USER_ITEM =>
      if IT.H /= null then
        ADR := IT.H.all;
        if ADR /= NULL_ADDRESS then
          declare
            procedure MY_ITEM ( THE_WINDOW :WINDOW; ITEM_NO :ITEM_NUM );
            pragma INTERFACE( ADA, MY_ITEM );
            for MY_ITEM use at ADR;
          begin
            MY_ITEM( D.all.all.E.WIN, N );
          end;
        end if;
      end if;
    when others => null;
  end case;
end TRACE_ITEM;

--|       PROCEDURE TRACE
procedure TRACE ( D :DIALOG; LIMITE :RGN_HDL ) is								--| LE DIALOGUE (S'IL EST VISIBLE), DANS LA DECOUPE
  SAUVE		        : constant GRAF_PORT	        := GET_PORT;					--| DE SON PORT INTER LIMITE (NULLE : PAS DE
  W		        : WINDOW;									--| LIMITE) : LES CONTROLES, LES ITEMS, PUIS POUR
  PLUME		        : PEN_STATE;								--| UNE ALERTE SON ICONE ET LE CONTOUR DE SON BOUTON
  AVANT, DECOUPE	        : RGN_HDL;									--| PAR DEFAUT (3 POINTS D'EPAISSEUR, A 4 POINTS DU
  IT		        : ITEM_RECORD;								--| BOUTON). LOT 6Q : LE PORT COURANT, LA DECOUPE
  A		        : SHORT;									--| ET LA PLUME DU PORT DU DIALOGUE SONT RENDUS (LE
  R		        : RECT;									--| PORT COURANT ETAIT SUPPOSE ETRE CELUI DU
begin												--| DIALOGUE ; LE CADRE D'UN CHAMP REMPLACAIT LA
  if D = null then return; end if;									--| DECOUPE)
  W := D.all.all.E.WIN;
  if W = NO_WINDOW or else not WINDOWS.VISIBLE( W ) then return; end if;
  SET_PORT( PORT_OF( W ) );
  PLUME := GET_PEN_STATE;
  AVANT := NEW_RGN; DECOUPE := NEW_RGN;
  GET_CLIP( AVANT );
  if LIMITE = null then COPY_RGN( AVANT, DECOUPE ); else SECT_RGN( AVANT, LIMITE, DECOUPE ); end if;
  SET_CLIP( DECOUPE );
  CONTROLS.DRAW_CONTROLS( W );
  for N in 1 .. NOMBRE( D ) loop
    TRACE_ITEM( D, N, DECOUPE );
  end loop;
  SET_CLIP( DECOUPE );
  if D.all.all.E.ICONE /= null then PLOT_ICON( LIEU_ICONE, TO_ICON_HDL( D.all.all.E.ICONE ) ); end if;
  A := D.all.all.E.A_DEF_ITEM;
  if D.all.all.E.CONTOUR and then A >= 1 and then VALIDE( D, ITEM_ID( A ) ) then
    IT := D.all.all.T( ITEM_ID( A ) );
    if IT.KIND = BUTTON and then not CACHE( IT.BOUNDS ) then
      R := IT.BOUNDS;
      INSET_RECT( R, ( H => -4, V => -4 ) );
      PEN_NORMAL;
      PEN_SIZE( 3, 3 );
      FRAME_ROUND_RECT( R, 16, 16 );
    end if;
  end if;
  SET_CLIP( AVANT );
  DISPOSE_RGN( AVANT ); DISPOSE_RGN( DECOUPE );
  SET_PEN_STATE( PLUME );
  SET_PORT( SAUVE );
end TRACE;

--|       PROCEDURE DRAW_DIALOG
procedure DRAW_DIALOG ( THE_DIALOG :DIALOG ) is								--| TOUT LE DIALOGUE, DANS LA DECOUPE DE SON PORT
begin
  TRACE( THE_DIALOG, null );
end DRAW_DIALOG;

--|       PROCEDURE UPDATE_DIALOG
procedure UPDATE_DIALOG ( THE_DIALOG :DIALOG; RGN_UPDATE :RGN_HDL ) is					--| DANS LA REGION SEULEMENT (LOT 6Q : LA DECOUPE
begin												--| DU PORT N'ETAIT JAMAIS RENDUE)
  TRACE( THE_DIALOG, RGN_UPDATE );
end UPDATE_DIALOG;

--|---------------------------------------------------------------------------------------------------------------------
--|       HANDLING DIALOG EVENTS
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION FIND_D_ITEM
function FIND_D_ITEM ( PT :POINT; DANS :DIALOG ) return ITEM_ID is						--| LE PREMIER ITEM DONT LA BOITE CONTIENT PT (EN
begin												--| COORDONNEES DU DIALOGUE), 0 S'IL N'Y EN A PAS ;
  for N in 1 .. NOMBRE( DANS ) loop									--| UN ITEM CACHE N'EST PAS TROUVE
    if PT_IN_RECT( PT, DANS.all.all.T( N ).BOUNDS ) then return N; end if;
  end loop;
  return NO_ITEM_ID;
end FIND_D_ITEM;

--|       FUNCTION BOUTON_ACTIF
function BOUTON_ACTIF ( D :DIALOG; N :ITEM_ID ) return BOOLEAN is						--| N EST UN BOUTON VISIBLE, L'ITEM EST ACTIF ET LE
  IT		        : ITEM_RECORD;								--| CONTROLE N'EST PAS GRISE
  PART		        : CONTROL_PART;
begin
  if not VALIDE( D, N ) then return FALSE; end if;
  IT := D.all.all.T( N );
  if IT.KIND /= BUTTON or else not IT.ENABLED or else IT.H = null or else CACHE( IT.BOUNDS ) then return FALSE; end if;
  PART := TEST_CONTROL( TO_CONTROL( IT.H ), ( H => ( IT.BOUNDS.TOP_LEFT.H + IT.BOUNDS.BOT_RIGHT.H ) / 2,
    V => ( IT.BOUNDS.TOP_LEFT.V + IT.BOUNDS.BOT_RIGHT.V ) / 2 ) );
  return PART /= NOTHING and PART /= INACTIVE;
end BOUTON_ACTIF;

--|       PROCEDURE STD_FILTER
procedure STD_FILTER ( D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is			--| LE FILTRE STANDARD (STD_FILTER_PROC). LOT 6Q :
  C		        : CHARACTER;								--| RETOUR ET ENTREE VALENT LE BOUTON PAR DEFAUT
  CIBLE		        : ITEM_ID;									--| (A_DEF_ITEM), ECHAP ET COMMANDE-POINT L'ITEM 2,
  CT		        : CONTROL;									--| SI C'EST UN BOUTON ACTIF : IL S'ALLUME UN
begin												--| INSTANT ET SON NUMERO EST RENDU. SINON LA
  ITEM_HIT := NO_ITEM_ID;										--| TOUCHE EST AVALEE (GOT, AVEC L'ITEM 0) : ELLE
  GOT := FALSE;											--| N'EST PAS FRAPPEE DANS LE CHAMP DE SAISIE.
  if D = null or else ( EVT.WHAT /= KEY_DOWN and EVT.WHAT /= AUTO_KEY ) then return; end if;			--| (RETOUR RENDAIT L'ITEM 1 SANS REGARDER SI
  C := CHARACTER'VAL( EVT.VALUE mod 256 );								--| C'ETAIT UN BOUTON, NI S'IL ETAIT ACTIF)
  if C = ASCII.CR or C = ASCII.ETX then
    if D.all.all.E.A_DEF_ITEM < 1 then CIBLE := NO_ITEM_ID; else CIBLE := ITEM_ID( D.all.all.E.A_DEF_ITEM ); end if;
  elsif C = ASCII.ESC or ( C = '.' and EVT.MODIF( ALT ) ) then
    CIBLE := CANCEL;
  else
    return;
  end if;
  GOT := TRUE;
  if EVT.WHAT = KEY_DOWN and then BOUTON_ACTIF( D, CIBLE ) then
    CT := TO_CONTROL( D.all.all.T( CIBLE ).H );
    HILITE_CONTROL( CT, BUTTON_OR_BOX );
    delay 0.13;
    HILITE_CONTROL( CT, NOTHING );
    ITEM_HIT := CIBLE;
  end if;
end STD_FILTER;

--|       FUNCTION IS_DIALOG_EVENT
function IS_DIALOG_EVENT ( THE_EVENT :EVENT_RECORD ) return BOOLEAN is					--| L'EVENEMENT REGARDE UN DIALOGUE : LA MISE A JOUR
  W, DEVANT	        : WINDOW;									--| OU L'ACTIVATION D'UNE FENETRE DE DIALOGUE ; UN
  PART		        : WIN_ZONE;									--| CLIC DANS LE CONTENU DU DIALOGUE DE DEVANT ; LE
begin												--| RESTE (LE CLAVIER, L'EVENEMENT NUL) QUAND LA
  case THE_EVENT.WHAT is										--| FENETRE DE DEVANT EST UN DIALOGUE. LOT 6Q : LA
    when UPDATE_EVENT | ACTIVATE_EVENT =>								--| MISE A JOUR ET LA DESACTIVATION D'UN DIALOGUE
      W := TO_WINDOW( THE_EVENT.MESSAGE );								--| QUI N'EST PAS DEVANT N'EN ETAIENT PAS
      return W /= NO_WINDOW and then WINDOWS.GET_W_KIND( W ) = DIALOG_KIND;
    when MOUSE_DOWN =>
      DEVANT := FRONT_WINDOW;
      if DEVANT = NO_WINDOW or else WINDOWS.GET_W_KIND( DEVANT ) /= DIALOG_KIND then return FALSE; end if;
      FIND_WINDOW( THE_EVENT.WHERE, W, PART );
      return W = DEVANT and PART = IN_CONTENT;
    when others =>
      DEVANT := FRONT_WINDOW;
      return DEVANT /= NO_WINDOW and then WINDOWS.GET_W_KIND( DEVANT ) = DIALOG_KIND;
  end case;
end IS_DIALOG_EVENT;

--|       PROCEDURE DIALOG_SELECT
procedure DIALOG_SELECT ( THE_EVENT :EVENT_RECORD; THE_DIALOG :DIALOG; ITEM_HIT :out ITEM_ID; HIT :out BOOLEAN ) is
  SAUVE		        : constant GRAF_PORT	        := GET_PORT;					--| UN EVENEMENT DU DIALOGUE. HIT : L'ITEM ITEM_HIT
  D		        : constant DIALOG	        := THE_DIALOG;					--| EST TOUCHE ET IL EST ACTIF (ENABLED). LE PORT
  W, TOUCHEE	        : WINDOW;									--| COURANT EST RENDU (LOT 6Q : LE POINT DU CLIC
  PART		        : WIN_ZONE;									--| ETAIT RAMENE AU PORT COURANT, QUEL QU'IL SOIT,
  PT		        : POINT;									--| ET LA DECOUPE DE CE PORT REDUITE A LA BOITE DE
  N		        : ITEM_ID;									--| L'ITEM SANS ETRE RENDUE)
  IT		        : ITEM_RECORD;
  TEH		        : TE_HDL;
  C		        : CHARACTER;
begin
  HIT := FALSE;
  ITEM_HIT := NO_ITEM_ID;
  if D = null then return; end if;
  W := D.all.all.E.WIN;
  case THE_EVENT.WHAT is

    when MOUSE_DOWN =>										--| UN CLIC DANS LE CONTENU DU DIALOGUE (AILLEURS :
      FIND_WINDOW( THE_EVENT.WHERE, TOUCHEE, PART );							--| RIEN ; LE SON EST L'AFFAIRE DE MODAL_DIALOG)
      if TOUCHEE /= W or PART /= IN_CONTENT then return; end if;
      SET_PORT( PORT_OF( W ) );
      PT := GLOBAL_TO_LOCAL( THE_EVENT.WHERE );
      N := FIND_D_ITEM( PT, D );
      if N /= NO_ITEM_ID then
        IT := D.all.all.T( N );
        if IT.KIND = EDIT_TEXT then									--| UN CHAMP DE SAISIE : IL DEVIENT COURANT ET
          if D.all.all.E.EDIT_FIELD /= N then								--| S'OUVRE, LE CLIC Y POSE LE POINT D'INSERTION
            CHAMP_COURANT( D, N, ACTIF => TRUE, TOUT => FALSE );
          elsif not D.all.all.E.EDIT_OPEN then
            TE_ACTIVATE( D.all.all.E.TEXT_H );
            D.all.all.E.EDIT_OPEN := TRUE;
          end if;
          TE_CLICK( PT, THE_EVENT.MODIF( MAJUSCULE ), D.all.all.E.TEXT_H );
          ITEM_HIT := N;
          HIT := IT.ENABLED;
        elsif EST_CONTROLE( IT.KIND ) then								--| UN CONTROLE : SUIVI SI L'ITEM EST ACTIF (IL
          if IT.ENABLED and then IT.H /= null then							--| L'ETAIT TOUJOURS), TOUCHE SI LE BOUTON DE LA
            if TRACK_CONTROL( TO_CONTROL( IT.H ), PT ) /= NOTHING then					--| SOURIS Y EST RELACHE
              ITEM_HIT := N;
              HIT := TRUE;
            end if;
          end if;
        else											--| UN AUTRE ITEM (IL RENDAIT L'ITEM 0). LOT 6Q :
          ITEM_HIT := N;										--| LE CHAMP COURANT RESTE OUVERT APRES UN CLIC
          HIT := IT.ENABLED;										--| SUR UN AUTRE ITEM (IL ETAIT FERME, ET LA FRAPPE
        end if;											--| PERDUE JUSQU'AU PROCHAIN CLIC DANS UN CHAMP)
      end if;
      SET_PORT( SAUVE );

    when KEY_DOWN | AUTO_KEY =>									--| LA FRAPPE VA AU CHAMP COURANT S'IL EST OUVERT.
      if THE_EVENT.MODIF( ALT ) or else not D.all.all.E.EDIT_OPEN or else D.all.all.E.EDIT_FIELD = 0 then		--| LOT 6Q : UNE TOUCHE AVEC COMMANDE N'EST PAS
        return;											--| FRAPPEE ; TAB PASSE AU CHAMP VISIBLE SUIVANT,
      end if;											--| TOUT SELECTIONNE ; UNE AUTRE TOUCHE EST RENDUE
      SET_PORT( PORT_OF( W ) );									--| (HIT) SI LE CHAMP EST ACTIF (ELLE NE L'ETAIT
      C := CHARACTER'VAL( THE_EVENT.VALUE mod 256 );							--| JAMAIS) ; LA TOUCHE REPETEE (AUTO_KEY) COMPTE
      if C = ASCII.HT then
        N := CHAMP_SUIVANT( D, D.all.all.E.EDIT_FIELD );
        if N = NO_ITEM_ID then
          TEH := D.all.all.E.TEXT_H;
          TE_SET_SELECT( 0, TEH.all.all.E.TE_LENGTH, TEH );
        else
          CHAMP_COURANT( D, N, ACTIF => TRUE );
        end if;
      else
        TEH := D.all.all.E.TEXT_H;
        TE_KEY( C, TEH );
        D.all.all.E.TEXT_H := TEH;
        ITEM_HIT := D.all.all.E.EDIT_FIELD;
        HIT := D.all.all.T( D.all.all.E.EDIT_FIELD ).ENABLED;
      end if;
      SET_PORT( SAUVE );

    when UPDATE_EVENT =>										--| LA MISE A JOUR DE SA FENETRE
      if TO_WINDOW( THE_EVENT.MESSAGE ) = W then
        WINDOWS.BEGIN_UPDATE( W );
        TRACE( D, null );
        WINDOWS.END_UPDATE( W );
      end if;

    when ACTIVATE_EVENT =>										--| L'ACTIVATION DE SA FENETRE OUVRE LE CHAMP
      if TO_WINDOW( THE_EVENT.MESSAGE ) = W then								--| COURANT, SA DESACTIVATION LE FERME (LOT 6Q :
        SET_PORT( PORT_OF( W ) );									--| CELLE D'UNE AUTRE FENETRE LE FAISAIT AUSSI)
        TEH := D.all.all.E.TEXT_H;
        if THE_EVENT.MODIF( ACTIVATION ) then
          if D.all.all.E.EDIT_FIELD /= 0 and then TEH /= null then
            TE_ACTIVATE( TEH );
            D.all.all.E.EDIT_OPEN := TRUE;
          end if;
        elsif D.all.all.E.EDIT_OPEN then
          if TEH /= null then TE_DEACTIVATE( TEH ); end if;
          D.all.all.E.EDIT_OPEN := FALSE;
        end if;
        SET_PORT( SAUVE );
      end if;

    when EN_ARRIERE_PLAN =>
      if FRONT_WINDOW /= NO_WINDOW then HILITE_WINDOW( FRONT_WINDOW, FALSE ); end if;
    when EN_AVANT_PLAN =>
      if FRONT_WINDOW /= NO_WINDOW then HILITE_WINDOW( FRONT_WINDOW, TRUE ); end if;
    when others => null;
  end case;
end DIALOG_SELECT;

--|       FUNCTION MODAL_DIALOG
function MODAL_DIALOG ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is			--| LA BOUCLE D'UN DIALOGUE MODAL : REND LE NUMERO
  EVT		        : EVENT_RECORD;								--| DE L'ITEM ACTIF TOUCHE (0 POUR UN DIALOGUE NUL).
  I_HIT		        : ITEM_ID		        := NO_ITEM_ID;					--| CHAQUE EVENEMENT PASSE D'ABORD PAR LE FILTRE ;
  FILTER		        : ADDRESS		        := FILTER_PROC;					--| S'IL LE TRAITE (GOT) AVEC UN ITEM, CET ITEM EST
  G		        : constant GLOBALES.APROG_TASK_GLOBS := GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) );	--| RENDU ; AVEC L'ITEM 0, L'EVENEMENT EST TRAITE ET
  AUTRES		        : array ( 1 .. 8 ) of WINDOW;							--| LA BOUCLE CONTINUE (LOT 6Q : IL ETAIT RENDU, ET
  NB_AUTRES	        : NATURAL		        := 0;						--| LEVAIT CONSTRAINT_ERROR). SINON : UN CLIC HORS
  W		        : WINDOW;									--| DU DIALOGUE FAIT LE SON 1 ; LE RESTE VA A
												--| DIALOG_SELECT (LOT 6Q : LA TOUCHE REPETEE AUSSI).
  procedure NOTE_AUTRE ( W :WINDOW ) is									--| LOT 5F : LE PROGRAMME EST DANS UN DIALOGUE
    VIDE			: BOOLEAN;								--| (EN_DIALOGUE) ; LA MISE A JOUR D'UNE AUTRE DE
  begin												--| SES FENETRES EST VIDEE (ELLE REVIENDRAIT SANS
    if W = NO_WINDOW then return; end if;								--| CESSE) ET LA FENETRE NOTEE : ELLE SERA RETRACEE
    BEGIN_UPDATE( W );										--| A LA FIN DU DIALOGUE
    VIDE := EMPTY_RGN( PORT_OF( W ).all.all.O.VIS_RGN );
    END_UPDATE( W );
    if VIDE then return; end if;
    for I in 1 .. NB_AUTRES loop
      if AUTRES( I ) = W then return; end if;
    end loop;
    if NB_AUTRES < AUTRES'LAST then
      NB_AUTRES := NB_AUTRES + 1;
      AUTRES( NB_AUTRES ) := W;
    end if;
  end NOTE_AUTRE;

  procedure RETRACE_AUTRES is
    SAUVE			: constant GRAF_PORT	:= GET_PORT;
  begin
    for I in 1 .. NB_AUTRES loop
      SET_PORT( PORT_OF( AUTRES( I ) ) );
      INVAL_RECT( GET_PORT.all.all.O.PORT_RECT );
    end loop;
    SET_PORT( SAUVE );
  end RETRACE_AUTRES;

begin
  if D = null then return NO_ITEM_ID; end if;
  if FILTER = NULL_ADDRESS then FILTER := STD_FILTER_PROC; end if;
  W := D.all.all.E.WIN;
  G.all.EN_DIALOGUE := G.all.EN_DIALOGUE + 1;
  loop
    GET_NEXT_EVENT( EVERY_EVENT - KEY_UP - DISK_EVENT, EVT );
    if EVT.WHAT = NULL_EVENT and then D.all.all.E.EDIT_OPEN then						--| LE TRAIT D'INSERTION CLIGNOTE
      TE_IDLE( D.all.all.E.TEXT_H );
    end if;
    declare
      procedure MY_FILTER ( THE_DIALOG :DIALOG; THE_EVENT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );
      pragma INTERFACE( ADA, MY_FILTER );
      for MY_FILTER use at FILTER;
      GOT			  : BOOLEAN;
      HIT			  : BOOLEAN		  := FALSE;
    begin
      MY_FILTER( D, EVT, I_HIT, GOT );
      if GOT then
        HIT := I_HIT /= NO_ITEM_ID;
      elsif EVT.WHAT = UPDATE_EVENT and then TO_WINDOW( EVT.MESSAGE ) /= W then
        NOTE_AUTRE( TO_WINDOW( EVT.MESSAGE ) );
      elsif EVT.WHAT = MOUSE_DOWN and then not PT_IN_RGN( EVT.WHERE, WINDOWS.GET_W_STRUC_RGN( W ) ) then
        SONNE( 1 );
      elsif EVT.WHAT /= NULL_EVENT then
        DIALOG_SELECT( EVT, D, I_HIT, HIT );
      end if;
      exit when HIT;
    end;
  end loop;
  G.all.EN_DIALOGUE := G.all.EN_DIALOGUE - 1;
  RETRACE_AUTRES;
  return I_HIT;
exception
  when others =>
    G.all.EN_DIALOGUE := G.all.EN_DIALOGUE - 1;
    RETRACE_AUTRES;
    raise;
end MODAL_DIALOG;

--|       PROCEDURE DLG_CUT
procedure DLG_CUT ( THE_DIALOG :DIALOG ) is								--| COUPER, COPIER, COLLER, EFFACER DANS LE CHAMP
  TEH		        : TE_HDL;									--| COURANT ; SANS CHAMP COURANT : RIEN
begin
  if THE_DIALOG = null or else THE_DIALOG.all.all.E.EDIT_FIELD = 0 or else THE_DIALOG.all.all.E.TEXT_H = null then return; end if;
  TEH := THE_DIALOG.all.all.E.TEXT_H;
  TE_CUT( TEH );
  THE_DIALOG.all.all.E.TEXT_H := TEH;
end DLG_CUT;

--|       PROCEDURE DLG_COPY
procedure DLG_COPY ( THE_DIALOG :DIALOG ) is
begin
  if THE_DIALOG = null or else THE_DIALOG.all.all.E.EDIT_FIELD = 0 or else THE_DIALOG.all.all.E.TEXT_H = null then return; end if;
  TE_COPY( THE_DIALOG.all.all.E.TEXT_H );
end DLG_COPY;

--|       PROCEDURE DLG_PASTE
procedure DLG_PASTE ( THE_DIALOG :DIALOG ) is
  TEH		        : TE_HDL;
begin
  if THE_DIALOG = null or else THE_DIALOG.all.all.E.EDIT_FIELD = 0 or else THE_DIALOG.all.all.E.TEXT_H = null then return; end if;
  TEH := THE_DIALOG.all.all.E.TEXT_H;
  TE_PASTE( TEH );
  THE_DIALOG.all.all.E.TEXT_H := TEH;
end DLG_PASTE;

--|       PROCEDURE DLG_DELETE
procedure DLG_DELETE ( THE_DIALOG :DIALOG ) is
  TEH		        : TE_HDL;
begin
  if THE_DIALOG = null or else THE_DIALOG.all.all.E.EDIT_FIELD = 0 or else THE_DIALOG.all.all.E.TEXT_H = null then return; end if;
  TEH := THE_DIALOG.all.all.E.TEXT_H;
  TE_DELETE( TEH );
  THE_DIALOG.all.all.E.TEXT_H := TEH;
end DLG_DELETE;

--|---------------------------------------------------------------------------------------------------------------------
--|       INVOKING ALERTS
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION ALERT_ICON
function ALERT_ICON ( ID :SHORT; FILTER :ADDRESS; THE_ICON :TOOL_UTILS.ICON_HDL ) return ITEM_ID is			--| L'ALERTE DE LA RESSOURCE 'DLOG' ID. SON STADE
  H		        : constant MEMORY.HDL	        := RESOURCES.GET_RESOURCE( ( 'D', 'L', 'O', 'G' ), ID );	--| (0 A 3) MONTE A CHAQUE APPEL DE SUITE DE LA MEME
  SAUVE		        : constant GRAF_PORT	        := GET_PORT;					--| ALERTE ; IL DONNE LE SON, DIT SI LA BOITE EST
  E		        : ETATS.HDL;								--| MONTREE ET QUEL BOUTON EST CELUI PAR DEFAUT
  ST		        : STAGE;									--| (BOLD_ITM : OK, SINON ANNULER). REND L'ITEM
  D		        : DIALOG		        := null;						--| TOUCHE ; 0 SANS BOITE OU SI LA RESSOURCE MANQUE
  ATTRS		        : HDL_ATTRS;								--| (C'ETAIT CONSTRAINT_ERROR). LOT 6Q : L'ICONE ET
  R		        : ITEM_ID;									--| LE CONTOUR DU BOUTON PAR DEFAUT SONT DANS LA
begin												--| FICHE, DONC RETRACES A CHAQUE MISE A JOUR
  if H = null then return NO_ITEM_ID; end if;								--| (L'ICONE ETAIT TRACEE UNE FOIS ET PERDUE A LA
  E := ETAT_DU_PROGRAMME;										--| PREMIERE ; BOLD_ITM ETAIT IGNORE) ; LA FENETRE
  if E.all.all.O.ALERTE /= ID then									--| EST MONTREE ; LE PORT COURANT EST RENDU
    E.all.all.O.ALERTE := ID;
    E.all.all.O.STADE := 0;
  elsif E.all.all.O.STADE < 3 then
    E.all.all.O.STADE := E.all.all.O.STADE + 1;
  end if;
  ST := TO_DLOG_HDL( H ).all.all.E.STAGES( STAGE_NUM( E.all.all.O.STADE ) );
  SONNE( SHORT( ST.SOUND ) );
  if not ST.BOX_DRWN then return NO_ITEM_ID; end if;
  ATTRS := H_GET_STATE( H );
  HNO_PURGE( H );
  D := NEW_DIALOG( TO_DLOG_HDL( H ) );
  H_SET_STATE( H, ATTRS );
  if D = null then
    SET_PORT( SAUVE );
    return NO_ITEM_ID;
  end if;
  D.all.all.E.ICONE := ICNS.TO_HDL( THE_ICON );
  D.all.all.E.CONTOUR := TRUE;
  if ST.BOLD_ITM then D.all.all.E.A_DEF_ITEM := 1; else D.all.all.E.A_DEF_ITEM := 2; end if;
  if not WINDOWS.VISIBLE( D.all.all.E.WIN ) then SHOW_WINDOW( D.all.all.E.WIN ); end if;
  R := MODAL_DIALOG( D, FILTER );
  DISPOSE_DIALOG( D );
  SET_PORT( SAUVE );
  return R;
exception
  when others =>
    if D /= null then DISPOSE_DIALOG( D ); end if;
    SET_PORT( SAUVE );
    raise;
end ALERT_ICON;

--|       FUNCTION ALERT
function ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is			--| SANS ICONE
begin
  return ALERT_ICON( ALERT_ID, FILTER_PROC, null );
end ALERT;

--|       FUNCTION STOP_ALERT
function STOP_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is
begin
  return ALERT_ICON( ALERT_ID, FILTER_PROC, TOOL_UTILS.GET_ICON( ALERT_ICON_ID ) );
end STOP_ALERT;

--|       FUNCTION NOTE_ALERT
function NOTE_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is
begin
  return ALERT_ICON( ALERT_ID, FILTER_PROC, TOOL_UTILS.GET_ICON( NOTE_ICON_ID ) );
end NOTE_ALERT;

--|       FUNCTION CAUTION_ALERT
function CAUTION_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is
begin
  return ALERT_ICON( ALERT_ID, FILTER_PROC, TOOL_UTILS.GET_ICON( CAUTION_ICON_ID ) );
end CAUTION_ALERT;

--|       PROCEDURE COULD_ALERT
procedure COULD_ALERT ( ALERT_ID :SHORT ) is								--| UNE ALERTE EST UNE RESSOURCE 'DLOG' (LOT 6Q :
begin												--| NE FAISAIT RIEN)
  COULD_DIALOG( ALERT_ID );
end COULD_ALERT;

--|       PROCEDURE FREE_ALERT
procedure FREE_ALERT ( ALERT_ID :SHORT ) is
begin
  FREE_DIALOG( ALERT_ID );
end FREE_ALERT;

--|       FUNCTION GET_ALRT_STAGE
function GET_ALRT_STAGE return SHORT is									--| LE STADE DE LA DERNIERE ALERTE DU PROGRAMME, -1
  E		        : constant ETATS.HDL	        := ETAT_LU;						--| AVANT LA PREMIERE ET APRES RESET_ALRT_STAGE
begin
  if E = null then return -1; end if;
  return E.all.all.O.STADE;
end GET_ALRT_STAGE;

--|       PROCEDURE RESET_ALRT_STAGE
procedure RESET_ALRT_STAGE is										--| LA PROCHAINE ALERTE SERA AU STADE 0
  E		        : constant ETATS.HDL	        := ETAT_LU;
begin
  if E /= null then E.all.all.O.STADE := -1; end if;
end RESET_ALRT_STAGE;

--|       PROCEDURE SET_DIALOG_ICON
procedure SET_DIALOG_ICON ( THE_DIALOG :DIALOG; THE_ICON :TOOL_UTILS.ICON_HDL ) is				--| LOT 6S : L'ICONE EST NOTEE DANS LA FICHE, COMME
  SAUVE		        : constant GRAF_PORT	        := GET_PORT;					--| CELLE D'UNE ALERTE (LOT 6Q) : LE TRACE DU DIALOGUE
begin												--| LA RETRACE. LE BUREAU, DISK_INIT ET STANDARD FILE
  if THE_DIALOG = null then return; end if;								--| LA TRACAIENT EUX-MEMES APRES DRAW_DIALOG : ELLE
  THE_DIALOG.all.all.E.ICONE := ICNS.TO_HDL( THE_ICON );							--| ETAIT PERDUE A LA PREMIERE MISE A JOUR. SI LE
  if WINDOWS.VISIBLE( THE_DIALOG.all.all.E.WIN ) then							--| DIALOGUE EST DEJA A L'ECRAN, SA PLACE EST A
    SET_PORT( PORT_OF( THE_DIALOG.all.all.E.WIN ) );							--| RETRACER ; LE PORT COURANT EST RENDU
    INVAL_RECT( LIEU_ICONE );
    SET_PORT( SAUVE );
  end if;
end SET_DIALOG_ICON;

--|---------------------------------------------------------------------------------------------------------------------
--|       MANIPULATING ITEMS IN DIALOGS AND ALERTS
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE PARAM_TEXT
procedure PARAM_TEXT ( PARAM0 :STRING; PARAM1, PARAM2, PARAM3 :STRING := "" ) is				--| LES TEXTES QUI REMPLACENT ^0 A ^3 DANS LES
  E		        : constant ETATS.HDL	        := ETAT_DU_PROGRAMME;					--| TEXTES FIXES DES DIALOGUES DU PROGRAMME, AU
												--| TRACE (255 CARACTERES AU PLUS CHACUN)
  procedure POSE ( K :NATURAL; S :STRING ) is
    L			: NATURAL			:= S'LENGTH;
  begin
    if L > 255 then L := 255; end if;
    E.all.all.O.PARAMS( K ).LEN := UBYTE( L );
    E.all.all.O.PARAMS( K ).S( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 );
  end POSE;

begin
  POSE( 0, PARAM0 ); POSE( 1, PARAM1 ); POSE( 2, PARAM2 ); POSE( 3, PARAM3 );
end PARAM_TEXT;

--|       PROCEDURE GET_D_ITEM
procedure GET_D_ITEM ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID; ITEM_TYP :out ITEM_TYPE; ENABLED :out BOOLEAN; ITEM :out HDL;
      BOX :out RECT ) is										--| L'ITEM ; HORS DE LA TABLE OU DIALOGUE NUL : UN
  IT		        : ITEM_RECORD;								--| ITEM UTILISATEUR INACTIF, SANS POIGNEE, DE
begin												--| BOITE VIDE (C'ETAIT CONSTRAINT_ERROR)
  if not VALIDE( THE_DIALOG, ITEM_NO ) then
    ITEM_TYP := USER_ITEM; ENABLED := FALSE; ITEM := null; BOX := RECT_VIDE;
    return;
  end if;
  IT := THE_DIALOG.all.all.T( ITEM_NO );
  ITEM_TYP := IT.KIND; ENABLED := IT.ENABLED; ITEM := IT.H; BOX := IT.BOUNDS;
end GET_D_ITEM;

--|       PROCEDURE SET_D_ITEM
procedure SET_D_ITEM ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID; ITEM_TYP :ITEM_TYPE; ENABLED :BOOLEAN; ITEM :HDL; BOX :RECT ) is
  D		        : constant DIALOG	        := THE_DIALOG;					--| L'ITEM EST REMPLACE (RIEN N'EST TRACE NI
  SAUVE		        : constant GRAF_PORT	        := GET_PORT;					--| RENDU). HORS DE LA TABLE : RIEN. LOT 6Q : SI
  TEH		        : TE_HDL;									--| C'ETAIT LE CHAMP COURANT, L'EDITEUR REPREND SON
  SD, SF		        : NATURAL;									--| TEXTE ET SA BOITE EN GARDANT LA SELECTION ;
  OUVERT		        : BOOLEAN;									--| S'IL N'EST PLUS UN CHAMP VISIBLE, LE CHAMP
begin												--| VISIBLE SUIVANT DEVIENT COURANT
  if not VALIDE( D, ITEM_NO ) then return; end if;
  D.all.all.T( ITEM_NO ) := ( KIND => ITEM_TYP, ENABLED => ENABLED, BOUNDS => BOX, H => ITEM );
  if D.all.all.E.EDIT_FIELD /= ITEM_NO then return; end if;
  SET_PORT( PORT_OF( D.all.all.E.WIN ) );
  OUVERT := D.all.all.E.EDIT_OPEN;
  TEH := D.all.all.E.TEXT_H;
  if ITEM_TYP = EDIT_TEXT and then not CACHE( BOX ) and then TEH /= null then
    SD := TEH.all.all.E.SEL_START; SF := TEH.all.all.E.SEL_END;
    TE_DEACTIVATE( TEH );
    CHARGE_CHAMP( D, ITEM_NO, TOUT => FALSE );
    TEH := D.all.all.E.TEXT_H;
    TE_SET_SELECT( SD, SF, TEH );
    if OUVERT then TE_ACTIVATE( TEH ); end if;
  else
    CHAMP_COURANT( D, CHAMP_SUIVANT( D, ITEM_NO ), ACTIF => OUVERT );
  end if;
  SET_PORT( SAUVE );
end SET_D_ITEM;

--|       PROCEDURE HIDE_D_ITEM
procedure HIDE_D_ITEM ( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM ) is						--| L'ITEM EST CACHE : SA BOITE DECALEE DE 16384,
  D		        : constant DIALOG	        := THE_DIALOG;					--| SA PLACE EFFACEE ET A METTRE A JOUR (AVEC LE
  SAUVE		        : constant GRAF_PORT	        := GET_PORT;					--| CADRE D'UN CHAMP, LE CONTOUR D'UN BOUTON).
  IT		        : ITEM_RECORD;								--| LOT 6Q : SON CONTROLE EST CACHE (IL RESTAIT, ET
  R		        : RECT;									--| REPONDAIT) ; SI C'ETAIT LE CHAMP COURANT, LE
begin												--| CHAMP VISIBLE SUIVANT LE DEVIENT (EDIT_FIELD
  if not VALIDE( D, THE_ITEM ) then return; end if;							--| DESIGNAIT ENCORE LE CHAMP CACHE)
  IT := D.all.all.T( THE_ITEM );
  if CACHE( IT.BOUNDS ) then return; end if;
  SET_PORT( PORT_OF( D.all.all.E.WIN ) );
  R := IT.BOUNDS;
  if IT.KIND = EDIT_TEXT then INSET_RECT( R, ( H => -3, V => -3 ) ); end if;
  if IT.KIND = BUTTON then INSET_RECT( R, ( H => -4, V => -4 ) ); end if;
  OFFSET_RECT( IT.BOUNDS, ( H => LOIN, V => 0 ) );
  D.all.all.T( THE_ITEM ).BOUNDS := IT.BOUNDS;
  if EST_CONTROLE( IT.KIND ) and then IT.H /= null then HIDE_CONTROL( TO_CONTROL( IT.H ) ); end if;
  if D.all.all.E.EDIT_FIELD = THE_ITEM then
    CHAMP_COURANT( D, CHAMP_SUIVANT( D, THE_ITEM ), ACTIF => D.all.all.E.EDIT_OPEN );
  end if;
  ERASE_RECT( R );
  INVAL_RECT( R );
  SET_PORT( SAUVE );
end HIDE_D_ITEM;

--|       PROCEDURE SHOW_D_ITEM
procedure SHOW_D_ITEM ( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM ) is						--| L'ITEM CACHE REVIENT : SA BOITE, SON CONTROLE,
  D		        : constant DIALOG	        := THE_DIALOG;					--| ET SA PLACE EST A METTRE A JOUR (LOT 6Q : ELLE
  SAUVE		        : constant GRAF_PORT	        := GET_PORT;					--| ETAIT VALIDEE, L'ITEM NE REVENAIT PAS A
  IT		        : ITEM_RECORD;								--| L'ECRAN). UN CHAMP DE SAISIE MONTRE DEVIENT LE
  R		        : RECT;									--| CHAMP COURANT S'IL N'Y EN A PAS, OUVERT SI LA
begin												--| FENETRE EST ACTIVE
  if not VALIDE( D, THE_ITEM ) then return; end if;
  IT := D.all.all.T( THE_ITEM );
  if not CACHE( IT.BOUNDS ) then return; end if;
  SET_PORT( PORT_OF( D.all.all.E.WIN ) );
  OFFSET_RECT( IT.BOUNDS, ( H => -LOIN, V => 0 ) );
  D.all.all.T( THE_ITEM ).BOUNDS := IT.BOUNDS;
  R := IT.BOUNDS;
  if IT.KIND = EDIT_TEXT then INSET_RECT( R, ( H => -3, V => -3 ) ); end if;
  if IT.KIND = BUTTON then INSET_RECT( R, ( H => -4, V => -4 ) ); end if;
  if EST_CONTROLE( IT.KIND ) and then IT.H /= null then SHOW_CONTROL( TO_CONTROL( IT.H ) ); end if;
  INVAL_RECT( R );
  if IT.KIND = EDIT_TEXT and then D.all.all.E.EDIT_FIELD = 0 then
    CHAMP_COURANT( D, THE_ITEM, ACTIF => HILITED( D.all.all.E.WIN ) );
  end if;
  SET_PORT( SAUVE );
end SHOW_D_ITEM;

--|       PROCEDURE GET_I_TEXT
procedure GET_I_TEXT ( ITEM :HDL; TEXT :in out STR255 ) is							--| LE TEXTE D'UN ITEM, SES 255 PREMIERS CARACTERES
  S		        : constant STRING	        := TEXTE_DE( TO_STRING_HDL( ITEM ) );			--| AU PLUS ; POIGNEE NULLE : VIDE (C'ETAIT
  L		        : NATURAL		        := S'LENGTH;					--| CONSTRAINT_ERROR DANS LES DEUX CAS)
begin
  if L > 255 then L := 255; end if;
  TEXT.LEN := UBYTE( L );
  TEXT.S( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 );
end GET_I_TEXT;

--|       PROCEDURE SET_I_TEXT
procedure SET_I_TEXT ( ITEM :HDL; TEXT :STRING ) is							--| LE TEXTE D'UN ITEM EST REMPLACE ET L'ITEM
  E		        : constant ETATS.HDL	        := ETAT_LU;						--| RETRACE (INSIDE MACINTOSH). LOT 6Q : LE
  SAUVE		        : constant GRAF_PORT	        := GET_PORT;					--| DIALOGUE DE L'ITEM EST CHERCHE DANS LA LISTE DU
  D		        : DIALOG;									--| PROGRAMME (RIEN N'ETAIT TRACE) ; SI C'EST LE
  TROUVE		        : ITEM_ID		        := NO_ITEM_ID;					--| CHAMP COURANT, L'EDITEUR REFAIT SES LIGNES, LE
  IT		        : ITEM_RECORD;								--| POINT D'INSERTION VA A LA FIN (SES LONGUEURS
  TEH		        : TE_HDL;									--| RESTAIENT CELLES DE L'ANCIEN TEXTE). POIGNEE
  AVANT		        : RGN_HDL;									--| NULLE : RIEN
begin
  if ITEM = null then return; end if;
  POSE_TEXTE( TO_STRING_HDL( ITEM ), TEXT );
  if E = null then return; end if;
  D := E.all.all.O.LISTE;
  while D /= null loop
    for N in 1 .. NOMBRE( D ) loop
      IT := D.all.all.T( N );
      if IT.H = ITEM and then ( IT.KIND = STATIC_TEXT or IT.KIND = EDIT_TEXT ) then
        TROUVE := N;
        exit;
      end if;
    end loop;
    exit when TROUVE /= NO_ITEM_ID;
    D := D.all.all.NEXT;
  end loop;
  if D = null then return; end if;
  SET_PORT( PORT_OF( D.all.all.E.WIN ) );
  if D.all.all.E.EDIT_FIELD = TROUVE and then D.all.all.E.TEXT_H /= null then
    TEH := D.all.all.E.TEXT_H;
    TE_SET_TEXT( TO_STRING_HDL( ITEM ), TEH );
    D.all.all.E.TEXT_H := TEH;
  end if;
  if WINDOWS.VISIBLE( D.all.all.E.WIN ) then
    AVANT := NEW_RGN;
    GET_CLIP( AVANT );
    TRACE_ITEM( D, TROUVE, AVANT );
    SET_CLIP( AVANT );
    DISPOSE_RGN( AVANT );
  end if;
  SET_PORT( SAUVE );
end SET_I_TEXT;

--|       PROCEDURE SEL_I_TEXT
procedure SEL_I_TEXT ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_NUM; STRT_SEL, END_SEL :NATURAL ) is			--| LE CHAMP DE SAISIE ITEM_NO DEVIENT COURANT ET
  D		        : constant DIALOG	        := THE_DIALOG;					--| S'OUVRE, AVEC CETTE SELECTION (RAMENEE AU
  SAUVE		        : constant GRAF_PORT	        := GET_PORT;					--| TEXTE). LOT 6Q : UN ITEM QUI N'EST PAS UN CHAMP
  IT		        : ITEM_RECORD;								--| DE SAISIE VISIBLE : RIEN (L'EDITEUR PRENAIT LE
  TEH		        : TE_HDL;									--| TEXTE D'UN BOUTON) ; L'EDITEUR PREND LA BOITE
begin												--| DU CHAMP (IL GARDAIT CELLE DU PRECEDENT)
  if not VALIDE( D, ITEM_NO ) then return; end if;
  IT := D.all.all.T( ITEM_NO );
  if IT.KIND /= EDIT_TEXT or else CACHE( IT.BOUNDS ) then return; end if;
  SET_PORT( PORT_OF( D.all.all.E.WIN ) );
  if D.all.all.E.EDIT_FIELD /= ITEM_NO or else D.all.all.E.TEXT_H = null then
    CHAMP_COURANT( D, ITEM_NO, ACTIF => FALSE, TOUT => FALSE );
  end if;
  TEH := D.all.all.E.TEXT_H;
  TE_SET_SELECT( STRT_SEL, END_SEL, TEH );
  if not D.all.all.E.EDIT_OPEN then
    TE_ACTIVATE( TEH );
    D.all.all.E.EDIT_OPEN := TRUE;
  end if;
  SET_PORT( SAUVE );
end SEL_I_TEXT;

--======================================================================================================================
begin
  STD_FILTER_PROC := STD_FILTER'ADDRESS;
  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_DIALOGS ) := DIALOGS_TOC'ADDRESS;
  end if;
--======================================================================================================================
end	IMPL;
--======================================================================================================================
