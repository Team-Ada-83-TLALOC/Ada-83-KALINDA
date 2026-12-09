--  BANC_DIALOGUES  BANC DE DIALOGUES (LOT 6Q), SANS BUREAU (PROGRAMME PRINCIPAL : ESSAI_DIALOGUES)
--
--  LANCE PAR scripts/essai_dialogues.sh, UNE GRAINE PAR EXECUTION. L'ENTREE STANDARD DONNE "I FA" ; LE FICHIER
--  ESSAI_DIALOGUES.PARAM DU REPERTOIRE COURANT DONNE LA GRAINE, LE NOMBRE D'OPERATIONS DE LA SCENE AU HASARD ET LA
--  SCENE A JOUER SEULE (0 : TOUTES ; -N : TOUTES SAUF LA SCENE N) ; UN QUATRIEME NOMBRE, 1, FIGE LES TEXTES DE PARAM_TEXT DANS LA SCENE AU HASARD (POUR
--  UN RELEVE SUR UN SYSTEME D'AVANT LE LOT 6Q, QUI LES REMPLACAIT A LA CREATION DU DIALOGUE).
--
--  LE BANC TIENT LA PLACE DU BUREAU (COMME BANC_MENUS). IL TIENT UN MODELE DU DIALOGUE A L'ESSAI : POUR CHAQUE ITEM
--  SON GENRE, S'IL EST ACTIF, SA BOITE, SON TEXTE, S'IL EST CACHE ; LE CHAMP DE SAISIE COURANT, S'IL EST OUVERT, SA
--  SELECTION ; LES QUATRE TEXTES DE PARAM_TEXT. APRES CHAQUE OPERATION, CONTROLE COMPARE LE SYSTEME AU MODELE :
--  - LE PORT COURANT EST CELUI QU'ON ATTEND ;
--  - CHAQUE ITEM : GET_D_ITEM (GENRE, ACTIF, BOITE, DECALEE DE 16384 S'IL EST CACHE), GET_I_TEXT, LE CONTROLE CACHE
--  OU NON ;
--  - LE CHAMP COURANT (EDIT_FIELD, EDIT_OPEN) ET SON EDITEUR (LE TEXTE EST CELUI DE L'ITEM, LA SELECTION) ;
--  - L'ECRAN : LE CONTENU DE LA FENETRE, LU A L'ECRAN, CONTRE L'IMAGE QUE LE MODELE TRACE DANS UN PLAN EN MEMOIRE
--  PAR LES COUCHES BASSES (TEXT_BOX POUR LES TEXTES, LES ^0 A ^3 REMPLACES ; UN CADRE AUTOUR D'UN CHAMP ; PLOT_ICON ;
--  L'ICONE ET LE CONTOUR DU BOUTON PAR DEFAUT D'UNE ALERTE). LES CONTROLES SONT RECOPIES DE L'ECRAN (CONTROLS A SON
--  BANC) : LE BANC VERIFIE SEULEMENT QU'UN CONTROLE VISIBLE EST TRACE.
--
--  LES REGLES ATTENDUES SONT CELLES DU LOT 6Q (INSIDE MACINTOSH I-397, "THE DIALOG MANAGER", ET LES DECISIONS DE
--  VINCENT) : LES ^0 A ^3 SONT REMPLACES AU TRACE ; TAB PASSE AU CHAMP SUIVANT, ENTREE VAUT RETOUR, ECHAP ET
--  COMMANDE-POINT RENDENT L'ITEM 2 SI C'EST UN BOUTON ACTIF ; LE CONTOUR EPAIS EST CELUI DU BOUTON PAR DEFAUT D'UNE
--  ALERTE ; LA FRAPPE DANS UN CHAMP ACTIF (ENABLED) FAIT REVENIR MODAL_DIALOG A CHAQUE TOUCHE.
--
--  A LA SCENE 5, LE BANC ECRIT "ACTION N PAS PAS ..." AVANT D'ENTRER DANS MODAL_DIALOG : LE SCRIPT JOUE LES PAS SUR
--  L'ECRAN XVFB ("C X Y" : UN CLIC ; "K TOUCHE" : UNE TOUCHE DE XDOTOOL). LES AUTRES TOUCHES SONT POSTEES PAR LE BANC
--  (POST_EVENT). UN FILTRE DE GARDE REND L'ITEM 99 SI MODAL_DIALOG N'EST PAS REVENU EN HUIT SECONDES.
--
--  SORTIE : "SCENE N TITRE", DES LIGNES "  ECHEC ..." (LES QUARANTE PREMIERES PAR SCENE), "  N ECHEC(S)" PAR SCENE EN
--  ECHEC, LES LIGNES "ACTION" POUR LE SCRIPT, PUIS "BILAN N ECHEC(S)".

with TEXT_IO, SYSTEM, UNCHECKED_CONVERSION, CALENDAR;
with ASM_CODE, TYPES, MEMORY, KALINDA, GLOBALES, FLOPPY_DRVR;
use  TYPES, KALINDA;

package body  BANC_DIALOGUES	is

  use SYSTEM, MEMORY, NOYAU, EVENTS, DRAW, WINDOWS, CONTROLS, TEXT_EDIT, DIALOGS;

  MOI		        : TSK;
  MES_GLOBALES	        : GLOBALES.PROG_TASK_GLOBS;
  ECHECS, ECHECS_SCENE      : NATURAL		        := 0;
  GRAINE, NB_OPS	        : INTEGER		        := 1;
  SEULE		        : INTEGER		        := 0;						--| UNE SCENE SEULEMENT (0 : TOUTES ; -N : SAUF LA N)
  MODE		        : INTEGER		        := 0;						--| 1 : LA SCENE AU HASARD NE CHANGE PAS LES PARAMETRES
  FIGE		        : BOOLEAN		        := FALSE;						--| (POUR LE RELEVE SUR UN SYSTEME D'AVANT LE LOT 6Q)
  GERME		        : LONG		        := 1;

  LARG		        : constant		        := 400;						--| LE CONTENU DU DIALOGUE A L'ESSAI
  HAUT		        : constant		        := 220;
  GAUCHE		        : constant		        := 300;						--| SON COIN A L'ECRAN
  DESSUS		        : constant		        := 200;
  CADRE		        : constant RECT	        := ( ( H => GAUCHE, V => DESSUS ), ( H => GAUCHE + LARG, V => DESSUS + HAUT ) );
  CONTENU		        : constant RECT	        := ( ( H => 0, V => 0 ), ( H => LARG, V => HAUT ) );
  LOIN		        : constant		        := 16384;						--| LE DECALAGE D'UN ITEM CACHE
  MAXI		        : constant		        := 12;						--| ITEMS DU MODELE
  MAXT		        : constant		        := 600;
  SANS_STYLE	        : constant STYLE	        := ( others => FALSE );
  LIEU_ICONE	        : constant RECT	        := ( ( H => 20, V => 10 ), ( H => 52, V => 42 ) );		--| L'ICONE D'UNE ALERTE

  subtype PLAN  is BITS_PLANE( 0 .. HAUT - 1, 0 .. LARG - 1 );

  type ITEM_M  is record
    GENRE			: ITEM_TYPE;
    ACTIF			: BOOLEAN;
    BOITE			: RECT;
    TEXTE			: STRING( 1 .. MAXT );
    LEN			: NATURAL;
    CACHE			: BOOLEAN;
    ICONE			: SHORT;									--| LE NUMERO DE L'ICONE (ICON_ITEM)
    PEINT			: BOOLEAN;								--| ITEM UTILISATEUR TRACE PAR LE BANC
  end record;

  M		        : array ( 1 .. MAXI ) of ITEM_M;
  NB		        : NATURAL		        := 0;
  D		        : DIALOG;
  COURANT		        : ITEM_ID		        := 0;						--| LE CHAMP DE SAISIE COURANT ATTENDU
  OUVERT		        : BOOLEAN		        := FALSE;
  ACTIVE		        : BOOLEAN		        := FALSE;						--| LA FENETRE A RECU SON ACTIVATION
  SD, SF		        : NATURAL		        := 0;						--| LA SELECTION ATTENDUE DU CHAMP COURANT
  P		        : array ( 0 .. 3 ) of STRING( 1 .. 255 );
  LP		        : array ( 0 .. 3 ) of NATURAL := ( others => 0 );
  POLICE		        : SHORT		        := 0;
  ANNEAU		        : ITEM_ID		        := 0;						--| LE BOUTON ENTOURE (ALERTE), 0 : AUCUN
  ICONE_ALERTE	        : SHORT		        := 0;						--| L'ICONE DE L'ALERTE
  AVEC_ICONE	        : BOOLEAN		        := FALSE;
  PORT_AVANT	        : GRAF_PORT;								--| LE PORT DU GESTIONNAIRE DE FENETRES
  PORT_ATTENDU	        : GRAF_PORT;
  PORT_MODELE	        : GRAF_PORT;
  VU, VOULU	        : PLAN;
  LISTE_MODELE	        : SHORT		        := -1;						--| LA LISTE DE CHAINES DES MODELES DU BANC
  ZONE_DIALOGUE	        : RECT		        := CONTENU;						--| LE CONTENU DU DIALOGUE A L'ESSAI
  ORIGINE		        : POINT		        := ( H => GAUCHE, V => DESSUS );			--| LE COIN DU CONTENU A L'ECRAN

  SONS		        : NATURAL		        := 0;						--| APPELS DE LA PROCEDURE DE SON
  DERNIER_SON	        : INTEGER		        := -1;
  TRACES		        : NATURAL		        := 0;						--| APPELS DE LA PROCEDURE DE L'ITEM UTILISATEUR
  TRACE_ITEM	        : INTEGER		        := 0;
  TRACE_PORT_JUSTE	        : BOOLEAN		        := TRUE;
  ADR_TRACE	        : ADDRESS;
  LIMITE_MODAL	        : CALENDAR.TIME;
  AVEC_RESSOURCES	        : BOOLEAN		        := FALSE;						--| LES MODELES D'ALERTE DU BANC SONT DES RESSOURCES
  FICHIER_RES	        : FILES.FILE_TYPE;

  ARMEMENTS	        : NATURAL		        := 0;
  GAINS		        : NATURAL		        := 0;
  RESTE_ARME	        : LONG		        := 0;
  CIBLE		        : MEMORY.HDL	        := null;						--| LE BLOC A DEPLACER (ZONE SERREE)
  COUSSIN		        : MEMORY.HDL	        := null;

  function  EN_POIGNEE  is new UNCHECKED_CONVERSION( DIALOG, MEMORY.HDL );
  function  EN_POIGNEE  is new UNCHECKED_CONVERSION( WINDOW, MEMORY.HDL );
  function  EN_POIGNEE  is new UNCHECKED_CONVERSION( ADDRESS, MEMORY.HDL );
  function  EN_POIGNEE  is new UNCHECKED_CONVERSION( DLOGS.HDL, MEMORY.HDL );
  function  EN_POIGNEE  is new UNCHECKED_CONVERSION( TOOL_UTILS.STRING_HDL, MEMORY.HDL );
  function  EN_POIGNEE  is new UNCHECKED_CONVERSION( CONTROL, MEMORY.HDL );
  function  EN_FENETRE  is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );
  function  EN_CONTROLE  is new UNCHECKED_CONVERSION( MEMORY.HDL, CONTROL );
  function  EN_TEXTE  is new UNCHECKED_CONVERSION( MEMORY.HDL, TOOL_UTILS.STRING_HDL );

--  LES DIALOGUES DU BANC

  type DESC  is record
    GENRE			: ITEM_TYPE;
    ACTIF			: BOOLEAN;
    ID			: SHORT;
    BOITE			: RECT;
  end record;
  type DESCS  is array ( POSITIVE range <> ) of DESC;

  SANS_ALERTE	        : constant STAGE_LIST	        := ( others => ( BOLD_ITM => FALSE, BOX_DRWN => FALSE, SOUND => 0 ) );

  GRAND		        : constant DESCS( 1 .. 12 )   := (						--| LES CHAINES DE LA STR# -1 : 1 OK, 2 ^0,
    1 => ( BUTTON, TRUE, 1, ( ( H => 20, V => 180 ), ( H => 84, V => 200 ) ) ),					--| 3 ANNULER, 4 SANS TITRE
    2 => ( BUTTON, TRUE, 3, ( ( H => 110, V => 180 ), ( H => 190, V => 200 ) ) ),
    3 => ( STATIC_TEXT, FALSE, 2, ( ( H => 70, V => 10 ), ( H => 390, V => 44 ) ) ),
    4 => ( EDIT_TEXT, FALSE, 4, ( ( H => 70, V => 60 ), ( H => 250, V => 76 ) ) ),
    5 => ( EDIT_TEXT, TRUE, 4, ( ( H => 70, V => 90 ), ( H => 250, V => 106 ) ) ),
    6 => ( ICON_ITEM, TRUE, TOOL_UTILS.DISK_ICON_ID, ( ( H => 20, V => 10 ), ( H => 52, V => 42 ) ) ),
    7 => ( USER_ITEM, TRUE, 0, ( ( H => 270, V => 60 ), ( H => 390, V => 106 ) ) ),
    8 => ( CHECK, TRUE, 1, ( ( H => 210, V => 180 ), ( H => 290, V => 200 ) ) ),
    9 => ( STATIC_TEXT, TRUE, 3, ( ( H => 70, V => 120 ), ( H => 390, V => 170 ) ) ),
    10 => ( RADIO, FALSE, 3, ( ( H => 300, V => 180 ), ( H => 390, V => 200 ) ) ),
    11 => ( PICT_ITEM, TRUE, 12345, ( ( H => 20, V => 120 ), ( H => 52, V => 152 ) ) ),
    12 => ( USER_CONTROL, TRUE, 7, ( ( H => 20, V => 60 ), ( H => 52, V => 92 ) ) ) );

  PETIT		        : constant DESCS( 1 .. 3 )    := (						--| LES ITEMS D'UNE ALERTE DU BANC
    1 => ( BUTTON, TRUE, 1, ( ( H => 20, V => 180 ), ( H => 84, V => 200 ) ) ),
    2 => ( BUTTON, TRUE, 3, ( ( H => 110, V => 180 ), ( H => 190, V => 200 ) ) ),
    3 => ( STATIC_TEXT, FALSE, 2, ( ( H => 70, V => 10 ), ( H => 390, V => 60 ) ) ) );

  HORS_LISTE	        : constant DESCS( 1 .. 7 )    := (						--| DES NUMEROS DE CHAINE AU BORD ET HORS DE LA LISTE
    1 => ( BUTTON, TRUE, 0, ( ( H => 20, V => 180 ), ( H => 84, V => 200 ) ) ),
    2 => ( STATIC_TEXT, TRUE, 5, ( ( H => 70, V => 10 ), ( H => 390, V => 28 ) ) ),
    3 => ( STATIC_TEXT, TRUE, 6, ( ( H => 70, V => 32 ), ( H => 390, V => 50 ) ) ),
    4 => ( STATIC_TEXT, TRUE, 7, ( ( H => 70, V => 54 ), ( H => 390, V => 72 ) ) ),
    5 => ( STATIC_TEXT, TRUE, 8, ( ( H => 70, V => 76 ), ( H => 390, V => 94 ) ) ),
    6 => ( STATIC_TEXT, TRUE, 99, ( ( H => 70, V => 98 ), ( H => 390, V => 116 ) ) ),
    7 => ( EDIT_TEXT, TRUE, -3, ( ( H => 70, V => 130 ), ( H => 250, V => 146 ) ) ) );

  ROM_1		        : constant DESCS( 1 .. 2 )    := (						--| CEUX DE L'ALERTE -1 DE LA ROM
    1 => ( BUTTON, TRUE, 1, ( ( H => 20, V => 78 ), ( H => 64, V => 98 ) ) ),
    2 => ( STATIC_TEXT, TRUE, 2, ( ( H => 62, V => 10 ), ( H => 375, V => 70 ) ) ) );

  NA		        : NATURAL		        := 0;						--| NUMERO DE L'ACTION DEMANDEE AU SCRIPT
  APPELS		        : NATURAL		        := 0;						--| APPELS DU FILTRE
  NULS		        : NATURAL		        := 0;
  PHASE		        : NATURAL		        := 0;
  TOUCHE_FIN	        : CHARACTER		        := ASCII.CR;
  OU_ALERTE	        : STRING( 1 .. 60 );
  L_OU		        : NATURAL		        := 0;

  DEPLACES	        : NATURAL		        := 0;						--| LE BLOC DU DIALOGUE A CHANGE DE PLACE (ZONE SERREE)

--______________________________________________________________________________________________________________________

  procedure DIT ( S :STRING ) is
  begin
    TEXT_IO.PUT_LINE( S );
    TEXT_IO.FLUSH;
  end DIT;

  procedure ECHEC ( S :STRING ) is
  begin
    ECHECS := ECHECS + 1;
    ECHECS_SCENE := ECHECS_SCENE + 1;
    if ECHECS_SCENE <= 40 then
      DIT( "  ECHEC " & S );
    end if;
  end ECHEC;

  procedure VERIFIE ( B :BOOLEAN; S :STRING ) is
  begin
    if not B then ECHEC( S ); end if;
  end VERIFIE;

  function  IMG ( N :LONG ) return STRING is
    S			: constant STRING		:= LONG'IMAGE( N );
  begin
    if N >= 0 then return S( S'FIRST + 1 .. S'LAST ); end if;
    return S;
  end IMG;

  function  IMG ( N :INTEGER ) return STRING is
  begin
    return IMG( LONG( N ) );
  end IMG;

  function  IMG ( R :RECT ) return STRING is
  begin
    return "(" & IMG( LONG( R.TOP_LEFT.H ) ) & "," & IMG( LONG( R.TOP_LEFT.V ) ) & ")-(" & IMG( LONG( R.BOT_RIGHT.H ) ) & ","
      & IMG( LONG( R.BOT_RIGHT.V ) ) & ")";
  end IMG;

  function  LISIBLE ( S :STRING ) return STRING is							--| LES CARACTERES DE COMMANDE EN ?
    R			: STRING( 1 .. S'LENGTH )	:= S;
  begin
    for I in R'RANGE loop
      if R( I ) < ' ' or R( I ) > '~' then R( I ) := '?'; end if;
    end loop;
    if R'LENGTH > 40 then return '"' & R( 1 .. 40 ) & """..."; end if;
    return '"' & R & '"';
  end LISIBLE;

  function  HASARD ( N :POSITIVE ) return NATURAL is							--| 0 .. N - 1 (LEHMER, METHODE DE SCHRAGE)
  begin
    GERME := 16807 * ( GERME mod 127773 ) - 2836 * ( GERME / 127773 );
    if GERME <= 0 then GERME := GERME + 2147483647; end if;
    return NATURAL( GERME mod LONG( N ) );
  end HASARD;

  procedure SCENE ( N :POSITIVE; TITRE :STRING ) is
  begin
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( LONG( ECHECS_SCENE ) ) & " ECHEC(S)" ); end if;
    ECHECS_SCENE := 0;
    DIT( "SCENE" & POSITIVE'IMAGE( N ) & " " & TITRE );
  end SCENE;

  function  BOITE ( G, H, DR, B :SHORT ) return RECT is
  begin
    return ( ( H => G, V => H ), ( H => DR, V => B ) );
  end BOITE;

--______________________________________________________________________________________________________________________
--  LA ZONE SERREE (COMME BANC_MENUS)

  function  GAGNE_DE_LA_PLACE ( NEED :SBYTES ) return SBYTES is						--| LA PLACE MANQUE : LE COUSSIN EST RENDU, ET LE
    H, BLOQUEUR		: MEMORY.HDL;								--| BLOC VISE EST DEPLACE
    T			: SBYTES;
    A			: ADDRESS;
  begin
    if COUSSIN = null then return 0; end if;
    DISPOS_HANDLE( COUSSIN );
    GAINS := GAINS + 1;
    if CIBLE /= null and then CIBLE /= GZ_SAVE_HND then							--| AGRANDI, LE BLOC N'A PLUS LA PLACE DE RESTER
      H := CIBLE; CIBLE := null;									--| OU IL EST ; IL REPREND ENSUITE SA TAILLE
      T := GET_HANDLE_SIZE( H );
      A := H.all;
      BLOQUEUR := NEW_HANDLE( 64 );									--| UN BLOC DERRIERE LUI, S'IL EST LE DERNIER
      SET_HANDLE_SIZE( H, LONG( T ) * 8 + 8192 );
      SET_HANDLE_SIZE( H, LONG( T ) * 8 );
      DISPOS_HANDLE( BLOQUEUR );
      if H.all /= A then DEPLACES := DEPLACES + 1; end if;
    end if;
    return 1;
  end GAGNE_DE_LA_PLACE;

  procedure CALIBRE is
    N			: LONG;
    H			: MEMORY.HDL;
    L1			: SBYTES;
  begin
    for K in 0 .. 6 loop
      MAX_MEM( N );
      begin
        H := NEW_HANDLE( N - LONG( K ) * 128 );
        L1 := FREE_MEM;
        DISPOS_HANDLE( H );
        if L1 > 0 then
          RESTE_ARME := LONG( K ) * 128;
          return;
        end if;
      exception
        when others => null;
      end;
    end loop;
    RESTE_ARME := 1024;
  end CALIBRE;

  procedure ARME ( H :MEMORY.HDL ) is									--| LA ZONE EST REMPLIE PAR UN COUSSIN : LA
    N			: LONG;									--| PREMIERE ALLOCATION QUI N'Y TIENT PAS APPELLE
  begin												--| GAGNE_DE_LA_PLACE, QUI DEPLACE LE BLOC DE H
    if COUSSIN /= null then DISPOS_HANDLE( COUSSIN ); end if;
    CIBLE := null;
    if H = null then return; end if;
    MAX_MEM( N );
    COUSSIN := NEW_HANDLE( N - RESTE_ARME );
    CIBLE := H;
    ARMEMENTS := ARMEMENTS + 1;
  end ARME;

  procedure DESARME is
  begin
    CIBLE := null;
    if COUSSIN /= null then DISPOS_HANDLE( COUSSIN ); end if;
  end DESARME;

--______________________________________________________________________________________________________________________
--  LE MODELE

  function  TEXTE_DE ( I :POSITIVE ) return STRING is
  begin
    return M( I ).TEXTE( 1 .. M( I ).LEN );
  end TEXTE_DE;

  procedure MET_TEXTE ( I :POSITIVE; S :STRING ) is
  begin
    M( I ).LEN := S'LENGTH;
    M( I ).TEXTE( 1 .. S'LENGTH ) := S;
  end MET_TEXTE;

  function  SUBSTITUE ( S :STRING ) return STRING is							--| LES ^0 A ^3 REMPLACES, EN UNE PASSE
    T			: constant STRING( 1 .. S'LENGTH ) := S;
    R			: STRING( 1 .. 6000 );
    L			: NATURAL			:= 0;
    I			: NATURAL			:= 1;
    K			: INTEGER;
  begin
    while I <= T'LAST loop
      if T( I ) = '^' and then I < T'LAST and then T( I + 1 ) in '0' .. '3' then
        K := CHARACTER'POS( T( I + 1 ) ) - CHARACTER'POS( '0' );
        R( L + 1 .. L + LP( K ) ) := P( K )( 1 .. LP( K ) );
        L := L + LP( K );
        I := I + 2;
      else
        L := L + 1;
        R( L ) := T( I );
        I := I + 1;
      end if;
    end loop;
    return R( 1 .. L );
  end SUBSTITUE;

  function  EST_TEXTE ( G :ITEM_TYPE ) return BOOLEAN is
  begin
    return G = STATIC_TEXT or G = EDIT_TEXT;
  end EST_TEXTE;

  function  EST_CONTROLE ( G :ITEM_TYPE ) return BOOLEAN is
  begin
    return G = BUTTON or G = CHECK or G = RADIO;
  end EST_CONTROLE;

  function  SUIVANT ( APRES :ITEM_ID ) return ITEM_ID is							--| LE CHAMP DE SAISIE VISIBLE QUI SUIT, EN
    K			: NATURAL			:= NATURAL( APRES );				--| REVENANT AU DEBUT ; 0 S'IL N'Y EN A PAS D'AUTRE
  begin
    for N in 1 .. NB loop
      K := K mod NB + 1;
      if K /= NATURAL( APRES ) and then M( K ).GENRE = EDIT_TEXT and then not M( K ).CACHE then
        return ITEM_ID( K );
      end if;
    end loop;
    return 0;
  end SUIVANT;

  procedure DEVIENT_COURANT ( I :ITEM_ID ) is								--| TOUT SON TEXTE EST SELECTIONNE
  begin
    COURANT := I;
    if I = 0 then
      OUVERT := FALSE; SD := 0; SF := 0;
    else
      SD := 0; SF := M( POSITIVE( I ) ).LEN;
    end if;
  end DEVIENT_COURANT;

  procedure PARAMS ( A, B, C, E :STRING ) is								--| PARAM_TEXT ET LE MODELE
    procedure UN ( K :NATURAL; S :STRING ) is
      L			  : NATURAL		  := S'LENGTH;
    begin
      if L > 255 then L := 255; end if;
      LP( K ) := L;
      P( K )( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 );
    end UN;
  begin
    UN( 0, A ); UN( 1, B ); UN( 2, C ); UN( 3, E );
    PARAM_TEXT( A, B, C, E );
  end PARAMS;

  procedure REND ( ZONE :RECT ) is									--| L'IMAGE DU MODELE DANS VOULU ; HORS DE ZONE,
    BM			: constant BIT_MAP		:= ( VOULU'ADDRESS, LARG / 8, CONTENU );		--| DU BLANC
    SAUVE			: constant GRAF_PORT	:= GET_PORT;
    R			: RECT;
  begin
    SET_PORT( PORT_MODELE );
    SET_PORT_BITS( BM );
    PEN_NORMAL; TEXT_FONT( POLICE ); TEXT_SIZE( 0 ); TEXT_FACE( SANS_STYLE ); TEXT_MODE( SRC_OR );
    CLIP_RECT( CONTENU );
    FILL_RECT( CONTENU, PAT_WHITE );
    for I in 1 .. NB loop
      if not M( I ).CACHE then
        R := M( I ).BOITE;
        case M( I ).GENRE is
          when STATIC_TEXT =>
            TEXT_BOX( SUBSTITUE( TEXTE_DE( I ) ), R, LEFT_JUST );
          when EDIT_TEXT =>
            TEXT_BOX( TEXTE_DE( I ), R, LEFT_JUST );
            INSET_RECT( R, ( H => -3, V => -3 ) );
            FRAME_RECT( R );
          when ICON_ITEM =>
            if TOOL_UTILS.ICNS."/="( TOOL_UTILS.GET_ICON( M( I ).ICONE ), null ) then
              TOOL_UTILS.PLOT_ICON( R, TOOL_UTILS.GET_ICON( M( I ).ICONE ) );
            end if;
          when USER_ITEM =>
            if M( I ).PEINT then PAINT_RECT( R ); end if;
          when BUTTON | CHECK | RADIO =>								--| RECOPIE DE L'ECRAN
            for V in R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1 loop
              for H in R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 loop
                if V in VU'RANGE( 1 ) and H in VU'RANGE( 2 ) then VOULU( V, H ) := VU( V, H ); end if;
              end loop;
            end loop;
          when others => null;
        end case;
      end if;
    end loop;
    if AVEC_ICONE then TOOL_UTILS.PLOT_ICON( LIEU_ICONE, TOOL_UTILS.GET_ICON( ICONE_ALERTE ) ); end if;
    if ANNEAU /= 0 then
      R := M( POSITIVE( ANNEAU ) ).BOITE;
      INSET_RECT( R, ( H => -4, V => -4 ) );
      PEN_SIZE( 3, 3 );
      FRAME_ROUND_RECT( R, 16, 16 );
      PEN_NORMAL;
    end if;
    SET_PORT( SAUVE );
    for V in VOULU'RANGE( 1 ) loop
      for H in VOULU'RANGE( 2 ) loop
        if not PT_IN_RECT( ( H => H, V => V ), ZONE ) then VOULU( V, H ) := FALSE; end if;
      end loop;
    end loop;
  end REND;

  procedure PHOTO ( I :in out PLAN ) is									--| LE CONTENU DU DIALOGUE, LU A L'ECRAN
    DST			: BIT_MAP			:= ( I'ADDRESS, LARG / 8, CONTENU );
  begin
    COPY_BITS( GLOBALES.SCREEN_BITMAP, DST, ( ORIGINE, ( H => ORIGINE.H + LARG, V => ORIGINE.V + HAUT ) ), CONTENU, SRC_COPY, null );
  end PHOTO;

  function  ITEM_EN ( H, V :SHORT ) return STRING is
  begin
    for I in 1 .. NB loop
      if PT_IN_RECT( ( H => H, V => V ), M( I ).BOITE ) then return ", DANS L'ITEM " & IMG( I ); end if;
    end loop;
    return ", HORS DES ITEMS";
  end ITEM_EN;

  function  ECRAN_JUSTE ( OU :STRING; ZONE :RECT ) return BOOLEAN is
    ED			: constant BOOLEAN		:= D.all.all.E.EDIT_OPEN and then TE_RECS."/="( D.all.all.E.TEXT_H, null );
    NOIRS			: NATURAL;
    R			: RECT;
  begin
    if ED then TE_DEACTIVATE( D.all.all.E.TEXT_H ); end if;							--| NI SELECTION NI TRAIT D'INSERTION SUR LA PHOTO
    PHOTO( VU );
    if ED then TE_ACTIVATE( D.all.all.E.TEXT_H ); end if;
    for V in VU'RANGE( 1 ) loop
      for H in VU'RANGE( 2 ) loop
        if not PT_IN_RECT( ( H => H, V => V ), ZONE_DIALOGUE ) then VU( V, H ) := FALSE; end if;			--| HORS DE LA FENETRE
      end loop;
    end loop;
    REND( ZONE );
    for I in 1 .. NB loop										--| UN CONTROLE VISIBLE EST TRACE
      R := M( I ).BOITE;
      if EST_CONTROLE( M( I ).GENRE ) and then not M( I ).CACHE and then EQUAL_RECT( SECT_RECT( R, ZONE ), R ) then
        NOIRS := 0;
        for V in R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1 loop
          for H in R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 loop
            if VU( V, H ) then NOIRS := NOIRS + 1; end if;
          end loop;
        end loop;
        if NOIRS < 30 then
          ECHEC( OU & " : LE CONTROLE DE L'ITEM " & IMG( I ) & " N'EST PAS TRACE" );
          return FALSE;
        end if;
      end if;
    end loop;
    if VU = VOULU then return TRUE; end if;
    for V in VU'RANGE( 1 ) loop
      for H in VU'RANGE( 2 ) loop
        if VU( V, H ) /= VOULU( V, H ) then
          ECHEC( OU & " : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (" & IMG( LONG( H ) ) & ","
            & IMG( LONG( V ) ) & ")" & ITEM_EN( H, V ) & ", " & BOOLEAN'IMAGE( VU( V, H ) ) & " A L'ECRAN)" );
          return FALSE;
        end if;
      end loop;
    end loop;
    return FALSE;
  end ECRAN_JUSTE;

  procedure SERVIR is										--| LES MISES A JOUR ET LES ACTIVATIONS VONT A
    E			: EVENT_RECORD;								--| DIALOG_SELECT ; JUSQU'A DEUX EVENEMENTS NULS
    N			: NATURAL			:= 0;
    I			: ITEM_ID;
    HIT			: BOOLEAN;
  begin
    for K in 1 .. 100 loop
      GET_NEXT_EVENT( EVERY_EVENT, E );
      if E.WHAT = NULL_EVENT then N := N + 1; else N := 0; end if;
      exit when N = 2;
      if ( E.WHAT = UPDATE_EVENT or E.WHAT = ACTIVATE_EVENT ) and then D /= null then
        if E.WHAT = ACTIVATE_EVENT and then E.MESSAGE = EN_POIGNEE( D.all.all.E.WIN ) then
          ACTIVE := E.MODIF( ACTIVATION );
          OUVERT := ACTIVE and COURANT /= 0;
        end if;
        DIALOG_SELECT( E, D, I, HIT );
        if HIT then ECHEC( "DIALOG_SELECT REND HIT POUR UNE MISE A JOUR OU UNE ACTIVATION" ); end if;
      end if;
      if E.WHAT = UPDATE_EVENT and then ( D = null or else E.MESSAGE /= EN_POIGNEE( D.all.all.E.WIN ) ) then		--| UNE AUTRE FENETRE :
        BEGIN_UPDATE( EN_FENETRE( E.MESSAGE ) );								--| SA MISE A JOUR EST VIDEE
        END_UPDATE( EN_FENETRE( E.MESSAGE ) );
      end if;
    end loop;
  end SERVIR;

  function  CONTROLE ( OU :STRING; ECRAN :BOOLEAN := TRUE; SERVI :BOOLEAN := TRUE ) return BOOLEAN is
    TY			: ITEM_TYPE;								--| FAUX AU PREMIER ECART (UNE LIGNE D'ECHEC)
    EN			: BOOLEAN;
    H			: MEMORY.HDL;
    B, R			: RECT;
    S			: STR255;
    L			: NATURAL;
    CT			: CONTROL;
  begin
    if SERVI then SERVIR; end if;
    if GET_PORT /= PORT_ATTENDU then
      ECHEC( OU & " : LE PORT COURANT N'EST PAS CELUI QU'ON ATTEND" );
      SET_PORT( PORT_ATTENDU );
      return FALSE;
    end if;
    if D = null then
      ECHEC( OU & " : PAS DE DIALOGUE" );
      return FALSE;
    end if;
    if D.all.all.T'LENGTH /= NB then
      ECHEC( OU & " : LE DIALOGUE A" & INTEGER'IMAGE( D.all.all.T'LENGTH ) & " ITEMS, ATTENDU" & INTEGER'IMAGE( NB ) );
      return FALSE;
    end if;
    for I in 1 .. NB loop
      GET_D_ITEM( D, ITEM_ID( I ), TY, EN, H, B );
      R := M( I ).BOITE;
      if M( I ).CACHE then OFFSET_RECT( R, ( H => LOIN, V => 0 ) ); end if;
      if TY /= M( I ).GENRE or EN /= M( I ).ACTIF or not EQUAL_RECT( B, R ) then
        ECHEC( OU & " : ITEM " & IMG( I ) & " : GET_D_ITEM REND " & ITEM_TYPE'IMAGE( TY ) & " " & BOOLEAN'IMAGE( EN ) & " "
          & IMG( B ) & ", ATTENDU " & ITEM_TYPE'IMAGE( M( I ).GENRE ) & " " & BOOLEAN'IMAGE( M( I ).ACTIF ) & " " & IMG( R ) );
        return FALSE;
      end if;
      if EST_TEXTE( TY ) then
        if H = null then
          ECHEC( OU & " : ITEM " & IMG( I ) & " : LA POIGNEE DU TEXTE EST NULLE" );
          return FALSE;
        end if;
        S.LEN := 0;
        GET_I_TEXT( H, S );
        L := M( I ).LEN;
        if L > 255 then L := 255; end if;
        if NATURAL( S.LEN ) /= L or else S.S( 1 .. L ) /= M( I ).TEXTE( 1 .. L ) then
          ECHEC( OU & " : ITEM " & IMG( I ) & " : GET_I_TEXT REND " & LISIBLE( S.S( 1 .. NATURAL( S.LEN ) ) ) & ", ATTENDU "
            & LISIBLE( M( I ).TEXTE( 1 .. L ) ) );
          return FALSE;
        end if;
      elsif EST_CONTROLE( TY ) then
        if H = null then
          ECHEC( OU & " : ITEM " & IMG( I ) & " : PAS DE CONTROLE" );
          return FALSE;
        end if;
        CT := EN_CONTROLE( H );									--| TEST_CONTROL NE VOIT QU'UN CONTROLE VISIBLE
        if ( TEST_CONTROL( CT, ( H => ( M( I ).BOITE.TOP_LEFT.H + M( I ).BOITE.BOT_RIGHT.H ) / 2, V => ( M( I ).BOITE.TOP_LEFT.V + M( I ).BOITE.BOT_RIGHT.V ) / 2 ) ) = NOTHING ) /= M( I ).CACHE then
          ECHEC( OU & " : ITEM " & IMG( I ) & " : LE CONTROLE EST " & BOOLEAN'IMAGE( not M( I ).CACHE ) & " (VISIBLE)" );
          return FALSE;
        end if;
      end if;
    end loop;
    if D.all.all.E.EDIT_FIELD /= COURANT or D.all.all.E.EDIT_OPEN /= OUVERT then
      ECHEC( OU & " : CHAMP COURANT" & ITEM_ID'IMAGE( D.all.all.E.EDIT_FIELD ) & " OUVERT " & BOOLEAN'IMAGE( D.all.all.E.EDIT_OPEN )
        & ", ATTENDU" & ITEM_ID'IMAGE( COURANT ) & " " & BOOLEAN'IMAGE( OUVERT ) );
      return FALSE;
    end if;
    if COURANT /= 0 then
      if TE_RECS."="( D.all.all.E.TEXT_H, null ) then
        ECHEC( OU & " : PAS D'EDITEUR POUR LE CHAMP COURANT" );
        return FALSE;
      end if;
      GET_D_ITEM( D, COURANT, TY, EN, H, B );
      declare
        T			    : TE_REC  renames D.all.all.E.TEXT_H.all.all.E;
      begin
        if EN_POIGNEE( T.H_TEXT ) /= H then
          ECHEC( OU & " : LE TEXTE DE L'EDITEUR N'EST PAS CELUI DE L'ITEM" & ITEM_ID'IMAGE( COURANT ) );
          return FALSE;
        end if;
        if NATURAL( T.TE_LENGTH ) /= M( POSITIVE( COURANT ) ).LEN or NATURAL( T.SEL_START ) /= SD or NATURAL( T.SEL_END ) /= SF
          or T.ACTIVE /= OUVERT or not EQUAL_RECT( T.VIEW_RECT, M( POSITIVE( COURANT ) ).BOITE ) then
          ECHEC( OU & " : EDITEUR : LONGUEUR" & NATURAL'IMAGE( NATURAL( T.TE_LENGTH ) ) & " SELECTION" & NATURAL'IMAGE( NATURAL( T.SEL_START ) )
            & NATURAL'IMAGE( NATURAL( T.SEL_END ) ) & " ACTIF " & BOOLEAN'IMAGE( T.ACTIVE ) & " VUE " & IMG( T.VIEW_RECT ) & ", ATTENDU"
            & NATURAL'IMAGE( M( POSITIVE( COURANT ) ).LEN ) & NATURAL'IMAGE( SD ) & NATURAL'IMAGE( SF ) & " " & BOOLEAN'IMAGE( OUVERT ) );
          return FALSE;
        end if;
      end;
    end if;
    if ECRAN and then VISIBLE( D.all.all.E.WIN ) then
      return ECRAN_JUSTE( OU, ZONE_DIALOGUE );
    end if;
    return TRUE;
  end CONTROLE;

  procedure CONTROLE ( OU :STRING; ECRAN :BOOLEAN := TRUE; SERVI :BOOLEAN := TRUE ) is
    B			: BOOLEAN;
  begin
    B := CONTROLE( OU, ECRAN, SERVI );
  end CONTROLE;

--______________________________________________________________________________________________________________________
--  LES DIALOGUES DU BANC

  function  CHAINE ( ID :SHORT ) return STRING is								--| LA CHAINE ID DE LA LISTE (CHACUNE PRECEDEE DE SA
    H			: constant TOOL_UTILS.STRING_HDL := EN_TEXTE( RESOURCES.GET_RESOURCE( ( 'S', 'T', 'R', '#' ), LISTE_MODELE ) );	--| LONGUEUR) ; VIDE HORS DE LA LISTE
    FIN, L		: NATURAL;
    IC			: NATURAL			:= 1;
  begin
    if TOOL_UTILS.STRS."="( H, null ) or ID < 1 then return ""; end if;
    FIN := H.all.all.E;
    for N in 2 .. ID loop
      if IC > FIN then return ""; end if;
      IC := IC + CHARACTER'POS( H.all.all.T( IC ) ) + 1;
    end loop;
    if IC > FIN then return ""; end if;
    L := CHARACTER'POS( H.all.all.T( IC ) );
    if IC + L > FIN then L := FIN - IC; end if;
    return STRING( H.all.all.T( IC + 1 .. IC + L ) );
  end CHAINE;

  function  MODELE_DE ( L :DESCS; VISIBLE :BOOLEAN := TRUE; TITRE :SHORT := 0; ETAPES :STAGE_LIST := SANS_ALERTE;
        PROC :SHORT := ALERT_FRAME; LISTE :SHORT := -1 ) return DLOGS.HDL is
    T			: constant DLOGS.HDL	:= DLOGS.NEW_HANDLE( L'LENGTH );
  begin
    T.all.all.E := ( TITLE_IDX => TITRE, STRS_ID => LISTE, BOUNDS => CADRE, PROC_ID => PROC, VISIBLE => VISIBLE, GO_AWAY => FALSE,
      STAGES => ETAPES, REF_CON => null );
    for I in L'RANGE loop
      T.all.all.T( ITEM_ID( I ) ) := ( KIND => L( I ).GENRE, ENABLED => L( I ).ACTIF, ID => L( I ).ID, BOUNDS => L( I ).BOITE );
    end loop;
    return T;
  end MODELE_DE;

  procedure MODELE_SELON ( L :DESCS ) is								--| LE MODELE D'UN DIALOGUE NEUF
  begin
    NB := L'LENGTH;
    COURANT := 0; OUVERT := FALSE; ACTIVE := FALSE; SD := 0; SF := 0; ANNEAU := 0; AVEC_ICONE := FALSE;
    for I in L'RANGE loop
      M( I ).GENRE := L( I ).GENRE; M( I ).ACTIF := L( I ).ACTIF; M( I ).BOITE := L( I ).BOITE;
      M( I ).CACHE := FALSE; M( I ).ICONE := L( I ).ID; M( I ).PEINT := FALSE; M( I ).LEN := 0;
      if EST_TEXTE( L( I ).GENRE ) then MET_TEXTE( I, CHAINE( L( I ).ID ) ); end if;
      if L( I ).GENRE = EDIT_TEXT and COURANT = 0 then DEVIENT_COURANT( ITEM_ID( I ) ); end if;
    end loop;
  end MODELE_SELON;

  procedure CREE ( L :DESCS; VISIBLE :BOOLEAN := TRUE ) is							--| NEW_DIALOG : LE PORT DU DIALOGUE DEVIENT COURANT
    T			: DLOGS.HDL		:= MODELE_DE( L, VISIBLE );
  begin
    ORIGINE := CADRE.TOP_LEFT; ZONE_DIALOGUE := CONTENU;
    D := NEW_DIALOG( T );
    DLOGS.DISPOS_HANDLE( T );
    MODELE_SELON( L );
    if D /= null then PORT_ATTENDU := PORT_OF( D.all.all.E.WIN ); end if;
  end CREE;

  procedure RETOUR_AU_PORT is										--| LE PORT DU GESTIONNAIRE REDEVIENT COURANT :
  begin												--| LES ROUTINES NE DOIVENT PAS DEPENDRE DU PORT
    SET_PORT( PORT_AVANT );
    PORT_ATTENDU := PORT_AVANT;
  end RETOUR_AU_PORT;

  procedure DETRUIT is
  begin
    if D /= null then
      DISPOSE_DIALOG( D );
      VERIFIE( D = null, "DISPOSE_DIALOG NE REMET PAS SON ARGUMENT A NUL" );
      D := null;
    end if;
    RETOUR_AU_PORT;
    SERVIR;
  end DETRUIT;

  procedure TRACEUR ( W :WINDOW; N :ITEM_NUM ) is								--| LA PROCEDURE D'UN ITEM UTILISATEUR : ELLE
  begin												--| PEINT BIEN PLUS QUE SA BOITE
    TRACES := TRACES + 1;
    TRACE_ITEM := INTEGER( N );
    if GET_PORT /= PORT_OF( W ) then
      TRACE_PORT_JUSTE := FALSE;
    else
      PAINT_RECT( ( ( H => -200, V => -200 ), ( H => 2000, V => 2000 ) ) );
    end if;
  end TRACEUR;

  procedure POSE_TRACEUR ( I :POSITIVE ) is
  begin
    SET_D_ITEM( D, ITEM_ID( I ), USER_ITEM, M( I ).ACTIF, EN_POIGNEE( ADR_TRACE'ADDRESS ), M( I ).BOITE );
    M( I ).GENRE := USER_ITEM;
    M( I ).PEINT := TRUE;
  end POSE_TRACEUR;

  procedure SON ( N :SHORT ) is									--| LA PROCEDURE DE SON DU BANC
  begin
    SONS := SONS + 1;
    DERNIER_SON := INTEGER( N ) mod 4;
  end SON;

  function  POIGNEE ( I :POSITIVE ) return MEMORY.HDL is							--| LA POIGNEE DE L'ITEM
    TY			: ITEM_TYPE;
    EN			: BOOLEAN;
    H			: MEMORY.HDL;
    B			: RECT;
  begin
    GET_D_ITEM( D, ITEM_ID( I ), TY, EN, H, B );
    return H;
  end POIGNEE;

  procedure RAFRAICHIT is										--| TOUT LE CONTENU EFFACE ET A REFAIRE
    SAUVE			: constant GRAF_PORT	:= GET_PORT;
  begin
    SET_PORT( PORT_OF( D.all.all.E.WIN ) );
    ERASE_RECT( GET_PORT.all.all.O.PORT_RECT );
    INVAL_RECT( GET_PORT.all.all.O.PORT_RECT );
    SET_PORT( SAUVE );
  end RAFRAICHIT;

--  LES OPERATIONS SUR LES ITEMS, ET CE QUE LE MODELE EN ATTEND

  procedure CACHE_ITEM ( I :POSITIVE ) is
  begin
    HIDE_D_ITEM( D, ITEM_ID( I ) );
    if not M( I ).CACHE then
      M( I ).CACHE := TRUE;
      if ITEM_ID( I ) = COURANT then									--| LE CHAMP VISIBLE SUIVANT DEVIENT COURANT
        DEVIENT_COURANT( SUIVANT( COURANT ) );
      end if;
    end if;
  end CACHE_ITEM;

  procedure MONTRE_ITEM ( I :POSITIVE ) is
  begin
    SHOW_D_ITEM( D, ITEM_ID( I ) );
    if M( I ).CACHE then
      M( I ).CACHE := FALSE;
      if M( I ).GENRE = EDIT_TEXT and COURANT = 0 then							--| UN CHAMP MONTRE DEVIENT COURANT S'IL N'Y EN
        DEVIENT_COURANT( ITEM_ID( I ) );								--| A PAS
        OUVERT := ACTIVE;
      end if;
    end if;
  end MONTRE_ITEM;

  procedure TEXTE_ITEM ( I :POSITIVE; S :STRING ) is							--| SET_I_TEXT : LE TEXTE EST POSE ET TRACE ; LE
  begin												--| POINT D'INSERTION DU CHAMP COURANT VA A LA FIN
    SET_I_TEXT( POIGNEE( I ), S );
    MET_TEXTE( I, S );
    if ITEM_ID( I ) = COURANT then SD := S'LENGTH; SF := S'LENGTH; end if;
  end TEXTE_ITEM;

  procedure SELECTIONNE ( I :NATURAL; A, B :NATURAL ) is							--| SEL_I_TEXT : UN CHAMP DE SAISIE VISIBLE
    L			: NATURAL;								--| SEULEMENT ; IL DEVIENT COURANT ET S'OUVRE
  begin
    SEL_I_TEXT( D, ITEM_NUM( I ), A, B );
    if I in 1 .. NB and then M( I ).GENRE = EDIT_TEXT and then not M( I ).CACHE then
      L := M( I ).LEN;
      COURANT := ITEM_ID( I ); OUVERT := TRUE;
      SD := A; SF := B;
      if SD > L then SD := L; end if;
      if SF > L then SF := L; end if;
      if SD > SF then L := SD; SD := SF; SF := L; end if;
    end if;
  end SELECTIONNE;

  function  EVT_TOUCHE ( C :CHARACTER; QUOI :EVENT_TYPE := KEY_DOWN; CMD :BOOLEAN := FALSE ) return EVENT_RECORD is
    E			: EVENT_RECORD;
  begin
    if QUOI = AUTO_KEY then
      E := ( WHAT => AUTO_KEY, VALUE => CHARACTER'POS( C ), MESSAGE => null, TIME => CALENDAR.CLOCK, WHERE => ( H => 0, V => 0 ),
        MODIF => ( others => FALSE ) );
    else
      E := ( WHAT => KEY_DOWN, VALUE => CHARACTER'POS( C ), MESSAGE => null, TIME => CALENDAR.CLOCK, WHERE => ( H => 0, V => 0 ),
        MODIF => ( others => FALSE ) );
    end if;
    E.MODIF( ALT ) := CMD;
    return E;
  end EVT_TOUCHE;

  function  EVT_CLIC ( LOCAL :POINT ) return EVENT_RECORD is						--| UN CLIC EN COORDONNEES DU DIALOGUE
  begin
    return ( WHAT => MOUSE_DOWN, VALUE => 0, MESSAGE => null, TIME => CALENDAR.CLOCK,
      WHERE => ( H => ORIGINE.H + LOCAL.H, V => ORIGINE.V + LOCAL.V ), MODIF => ( others => FALSE ) );
  end EVT_CLIC;

  function  EVT_ACTIVATION ( W :WINDOW; OUI :BOOLEAN ) return EVENT_RECORD is
    E			: EVENT_RECORD;
  begin
    E := ( WHAT => ACTIVATE_EVENT, VALUE => 0, MESSAGE => EN_POIGNEE( W ), TIME => CALENDAR.CLOCK, WHERE => ( H => 0, V => 0 ),
      MODIF => ( others => FALSE ) );
    E.MODIF( ACTIVATION ) := OUI;
    return E;
  end EVT_ACTIVATION;

  function  ENVOIE ( E :EVENT_RECORD; HIT_ATTENDU :BOOLEAN; ITEM_ATTENDU :ITEM_ID; OU :STRING ) return BOOLEAN is
    I			: ITEM_ID			:= 77;
    HIT			: BOOLEAN			:= FALSE;
  begin
    DIALOG_SELECT( E, D, I, HIT );
    if HIT /= HIT_ATTENDU or else ( HIT and then I /= ITEM_ATTENDU ) then
      ECHEC( OU & " : DIALOG_SELECT REND HIT " & BOOLEAN'IMAGE( HIT ) & " ITEM" & ITEM_ID'IMAGE( I ) & ", ATTENDU " & BOOLEAN'IMAGE( HIT_ATTENDU )
        & ITEM_ID'IMAGE( ITEM_ATTENDU ) );
      return FALSE;
    end if;
    return TRUE;
  end ENVOIE;

  procedure ENVOIE ( E :EVENT_RECORD; HIT_ATTENDU :BOOLEAN; ITEM_ATTENDU :ITEM_ID; OU :STRING ) is
    B			: BOOLEAN;
  begin
    B := ENVOIE( E, HIT_ATTENDU, ITEM_ATTENDU, OU );
  end ENVOIE;

  procedure REMPLACE_SELECTION ( S :STRING ) is								--| DANS LE TEXTE DU CHAMP COURANT DU MODELE
    I			: constant POSITIVE		:= POSITIVE( COURANT );
  begin
    MET_TEXTE( I, M( I ).TEXTE( 1 .. SD ) & S & M( I ).TEXTE( SF + 1 .. M( I ).LEN ) );
    SD := SD + S'LENGTH; SF := SD;
  end REMPLACE_SELECTION;

  function  FRAPPE ( C :CHARACTER; OU :STRING; QUOI :EVENT_TYPE := KEY_DOWN; CMD :BOOLEAN := FALSE ) return BOOLEAN is
    HIT			: BOOLEAN			:= FALSE;						--| UNE TOUCHE DONNEE A DIALOG_SELECT, ET CE QUE
    IT			: ITEM_ID			:= 0;						--| LE MODELE EN ATTEND
    N			: ITEM_ID;
  begin
    if OUVERT and not CMD then
      if C = ASCII.HT then										--| TAB : LE CHAMP VISIBLE SUIVANT, TOUT SELECTIONNE
        N := SUIVANT( COURANT );
        if N = 0 then N := COURANT; end if;
        DEVIENT_COURANT( N );
      elsif C = ASCII.BS then
        HIT := M( POSITIVE( COURANT ) ).ACTIF; IT := COURANT;
        if SD < SF then
          REMPLACE_SELECTION( "" );
        elsif SD > 0 then
          SD := SD - 1; REMPLACE_SELECTION( "" );
        end if;
      else
        HIT := M( POSITIVE( COURANT ) ).ACTIF; IT := COURANT;
        REMPLACE_SELECTION( ( 1 => C ) );
      end if;
    end if;
    return ENVOIE( EVT_TOUCHE( C, QUOI, CMD ), HIT, IT, OU );
  end FRAPPE;

  procedure FRAPPE ( C :CHARACTER; OU :STRING; QUOI :EVENT_TYPE := KEY_DOWN; CMD :BOOLEAN := FALSE ) is
    B			: BOOLEAN;
  begin
    B := FRAPPE( C, OU, QUOI, CMD );
  end FRAPPE;

  function  CENTRE ( I :POSITIVE ) return POINT is
  begin
    return ( H => ( M( I ).BOITE.TOP_LEFT.H + M( I ).BOITE.BOT_RIGHT.H ) / 2, V => ( M( I ).BOITE.TOP_LEFT.V + M( I ).BOITE.BOT_RIGHT.V ) / 2 );
  end CENTRE;

  function  CLIQUE ( I :POSITIVE; OU :STRING ) return BOOLEAN is						--| UN CLIC AU MILIEU D'UN ITEM VISIBLE, DONNE A
    HIT			: BOOLEAN			:= FALSE;						--| DIALOG_SELECT. LE BOUTON DE LA SOURIS N'EST
    BON			: BOOLEAN;								--| PAS ENFONCE : TRACK_CONTROL REND LA PARTIE DU POINT
  begin
    if M( I ).GENRE = EDIT_TEXT then
      COURANT := ITEM_ID( I ); OUVERT := TRUE;
      HIT := M( I ).ACTIF;
    elsif M( I ).GENRE /= USER_CONTROL then								--| UN CONTROLE N'EST SUIVI QUE SI L'ITEM EST ACTIF
      HIT := M( I ).ACTIF;
    end if;
    BON := ENVOIE( EVT_CLIC( CENTRE( I ) ), HIT, ITEM_ID( I ), OU );
    if M( I ).GENRE = EDIT_TEXT and then TE_RECS."/="( D.all.all.E.TEXT_H, null ) then				--| LE POINT D'INSERTION EST OU LE
      SD := NATURAL( D.all.all.E.TEXT_H.all.all.E.SEL_START );						--| CLIC L'A MIS
      SF := NATURAL( D.all.all.E.TEXT_H.all.all.E.SEL_END );
      if SD /= SF then
        ECHEC( OU & " : LE CLIC DANS UN CHAMP LAISSE UNE SELECTION" );
        BON := FALSE;
      end if;
    end if;
    return BON;
  end CLIQUE;

--______________________________________________________________________________________________________________________
--  SCENE 1

  procedure CREATION is
    L0, L1		: SBYTES;
    T			: DLOGS.HDL;
    TY			: ITEM_TYPE;
    EN			: BOOLEAN;
    H			: MEMORY.HDL;
    B			: RECT;
    I			: ITEM_ID;
    HIT			: BOOLEAN;
    S			: STR255;
    TITRE			: STRING( 1 .. 7 );
    procedure SANS_EXCEPTION ( N :POSITIVE ) is								--| UNE ROUTINE SUR UN DIALOGUE NUL OU UNE
      DN			  : DIALOG		  := null;					--| RESSOURCE ABSENTE
    begin
      case N is
        when 1 => DRAW_DIALOG( DN );
        when 2 => DISPOSE_DIALOG( DN );
        when 3 => I := MODAL_DIALOG( DN ); VERIFIE( I = 0, "MODAL_DIALOG D'UN DIALOGUE NUL REND" & ITEM_ID'IMAGE( I ) );
        when 4 => DIALOG_SELECT( EVT_TOUCHE( 'a' ), DN, I, HIT ); VERIFIE( not HIT, "DIALOG_SELECT D'UN DIALOGUE NUL REND HIT" );
        when 5 => GET_D_ITEM( DN, 1, TY, EN, H, B ); VERIFIE( H = null and not EN, "GET_D_ITEM D'UN DIALOGUE NUL REND UN ITEM" );
        when 6 => HIDE_D_ITEM( DN, 1 ); SHOW_D_ITEM( DN, 1 ); SEL_I_TEXT( DN, 1, 0, 0 ); SET_D_ITEM( DN, 1, BUTTON, TRUE, null, CONTENU );
        when 7 => DLG_CUT( DN ); DLG_COPY( DN ); DLG_PASTE( DN ); DLG_DELETE( DN );
        when 8 => UPDATE_DIALOG( DN, null );
        when 9 => VERIFIE( FIND_D_ITEM( ( H => 5, V => 5 ), DN ) = 0, "FIND_D_ITEM D'UN DIALOGUE NUL REND UN ITEM" );
        when 10 => DN := GET_NEW_DIALOG( 4321 ); VERIFIE( DN = null, "GET_NEW_DIALOG D'UN MODELE ABSENT REND UN DIALOGUE" );
        when 11 => DN := NEW_DIALOG( null ); VERIFIE( DN = null, "NEW_DIALOG D'UN MODELE NUL REND UN DIALOGUE" );
        when 12 => COULD_DIALOG( 4321 ); FREE_DIALOG( 4321 ); COULD_ALERT( 4321 ); FREE_ALERT( 4321 );
        when 13 => I := ALERT( 4321 ); VERIFIE( I = 0, "ALERT D'UN MODELE ABSENT REND" & ITEM_ID'IMAGE( I ) );
        when 14 => GET_I_TEXT( null, S ); VERIFIE( S.LEN = 0, "GET_I_TEXT D'UNE POIGNEE NULLE REND UN TEXTE" );
        when 15 => SET_I_TEXT( null, "abc" );
        when 16 => GET_D_ITEM( D, 0, TY, EN, H, B ); VERIFIE( H = null and not EN and EMPTY_RECT( B ), "GET_D_ITEM( 0 ) REND UN ITEM" );
        when 17 => GET_D_ITEM( D, 13, TY, EN, H, B ); VERIFIE( H = null and not EN and EMPTY_RECT( B ), "GET_D_ITEM( 13 ) REND UN ITEM" );
        when 18 => GET_D_ITEM( D, ITEM_ID'LAST, TY, EN, H, B );
        when 19 => SET_D_ITEM( D, 0, BUTTON, TRUE, null, CONTENU );
        when 20 => SET_D_ITEM( D, 13, BUTTON, TRUE, null, CONTENU );
        when others => null;
      end case;
    exception
      when others => ECHEC( "CAS" & POSITIVE'IMAGE( N ) & " DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION" );
    end SANS_EXCEPTION;
  begin
    SCENE( 1, "CREATION, ITEMS, DESTRUCTION" );
    PARAMS( "^0", "^1", "^2", "^3" );									--| DES PARAMETRES SANS EFFET : PARAM_TEXT EST ESSAYE A LA SCENE 2
    CREE( GRAND );
    if D = null then ECHEC( "NEW_DIALOG REND UN DIALOGUE NUL" ); return; end if;
    VERIFIE( GET_PORT = PORT_OF( D.all.all.E.WIN ), "NEW_DIALOG : LE PORT DU DIALOGUE N'EST PAS COURANT" );
    VERIFIE( GET_W_KIND( D.all.all.E.WIN ) = DIALOG_KIND, "NEW_DIALOG : LA FENETRE N'EST PAS DU GENRE DIALOGUE" );
    SET_PORT( PORT_ATTENDU );
    CONTROLE( "NEW_DIALOG", ECRAN => FALSE, SERVI => FALSE );
    RETOUR_AU_PORT;
    CONTROLE( "NEW_DIALOG, EVENEMENTS SERVIS" );
    for N in 16 .. 20 loop SANS_EXCEPTION( N ); end loop;							--| LES ITEMS HORS DE LA TABLE
    CONTROLE( "GET_D_ITEM ET SET_D_ITEM HORS DE LA TABLE" );
    VERIFIE( FRONT_WINDOW = D.all.all.E.WIN, "LE DIALOGUE N'EST PAS LA FENETRE DE DEVANT" );
    DETRUIT;
    VERIFIE( FRONT_WINDOW = NO_WINDOW, "DISPOSE_DIALOG LAISSE UNE FENETRE" );

    for N in 1 .. 15 loop SANS_EXCEPTION( N ); end loop;
    RETOUR_AU_PORT;

    CREE( GRAND ); RETOUR_AU_PORT; CONTROLE( "PREMIER TOUR" ); DETRUIT;					--| LA MEMOIRE REVIENT A SON NIVEAU
    L0 := FREE_MEM;
    for N in 1 .. 5 loop
      CREE( GRAND ); RETOUR_AU_PORT;
      CONTROLE( "TOUR" & INTEGER'IMAGE( N ), ECRAN => FALSE );
      DRAW_DIALOG( D );
      SELECTIONNE( 5, 1, 3 );
      FRAPPE( 'x', "TOUR" & INTEGER'IMAGE( N ) );
      TEXTE_ITEM( 3, "Un autre texte" );
      H := POIGNEE( 3 );										--| DEUX ITEMS PARTAGENT UN TEXTE : IL N'EST RENDU
      SET_D_ITEM( D, 3, STATIC_TEXT, FALSE, POIGNEE( 9 ), M( 3 ).BOITE );					--| QU'UNE FOIS (L'ANCIEN TEXTE DE L'ITEM 3 EST
      MEMORY.DISPOS_HANDLE( H );									--| RENDU ICI)
      DETRUIT;
    end loop;
    L1 := FREE_MEM;
    VERIFIE( L1 = L0, "CINQ DIALOGUES CREES PUIS DETRUITS : " & IMG( LONG( L0 - L1 ) ) & " OCTETS PERDUS" );

    declare											--| PLUSIEURS DIALOGUES : SET_I_TEXT RETROUVE LE
      X1, X2, X3		  : DIALOG;								--| SIEN APRES LA DESTRUCTION DU DERNIER CREE, PUIS
      T			  : DLOGS.HDL;								--| D'UN DIALOGUE DU MILIEU DE LA LISTE
      procedure INVISIBLE ( X :out DIALOG ) is
      begin
        T := MODELE_DE( PETIT, VISIBLE => FALSE );
        X := NEW_DIALOG( T );
        DLOGS.DISPOS_HANDLE( T );
        SET_PORT( PORT_AVANT );
      end INVISIBLE;
    begin
      CREE( GRAND ); RETOUR_AU_PORT;
      CONTROLE( "TROIS DIALOGUES : LE PREMIER" );
      INVISIBLE( X1 ); INVISIBLE( X2 );
      DISPOSE_DIALOG( X2 );
      TEXTE_ITEM( 3, "Apres la destruction du dernier dialogue cree" );
      CONTROLE( "SET_I_TEXT APRES LA DESTRUCTION DU DERNIER DIALOGUE CREE", SERVI => FALSE );
      INVISIBLE( X3 );
      DISPOSE_DIALOG( X1 );
      TEXTE_ITEM( 3, "Apres la destruction d'un dialogue du milieu" );
      CONTROLE( "SET_I_TEXT APRES LA DESTRUCTION D'UN DIALOGUE DU MILIEU DE LA LISTE", SERVI => FALSE );
      DISPOSE_DIALOG( X3 );
      TEXTE_ITEM( 9, "Le dialogue reste seul" );
      CONTROLE( "SET_I_TEXT, LE DIALOGUE RESTE SEUL", SERVI => FALSE );
      DETRUIT;
    exception
      when others => ECHEC( "PLUSIEURS DIALOGUES : EXCEPTION" ); D := null; RETOUR_AU_PORT;
    end;

    for ID in SHORT range -5 .. -1 loop									--| LES DIALOGUES DE LA ROM
      begin
        D := GET_NEW_DIALOG( ID );
        VERIFIE( D /= null, "GET_NEW_DIALOG(" & SHORT'IMAGE( ID ) & " ) REND UN DIALOGUE NUL" );
        if D /= null then
          SET_PORT( PORT_AVANT );
          DRAW_DIALOG( D );
          DISPOSE_DIALOG( D );
        end if;
      exception
        when others => ECHEC( "GET_NEW_DIALOG(" & SHORT'IMAGE( ID ) & " ) : EXCEPTION" );
      end;
      D := null;
      RETOUR_AU_PORT; SERVIR;
    end loop;

    begin												--| DES CHAINES HORS DE LA LISTE : DES TEXTES VIDES
      CREE( HORS_LISTE ); RETOUR_AU_PORT;
      CONTROLE( "DES NUMEROS DE CHAINE HORS DE LA LISTE" );
    exception
      when others => ECHEC( "DES NUMEROS DE CHAINE HORS DE LA LISTE : EXCEPTION" );
    end;
    DETRUIT;
    begin												--| LA LISTE DE CHAINES ABSENTE : DES TEXTES VIDES
      T := MODELE_DE( HORS_LISTE, TITRE => 2, PROC => 0, LISTE => 4321 );
      D := NEW_DIALOG( T );
      DLOGS.DISPOS_HANDLE( T );
      LISTE_MODELE := 4321;
      MODELE_SELON( HORS_LISTE );
      LISTE_MODELE := -1;
      if D /= null then PORT_ATTENDU := PORT_OF( D.all.all.E.WIN ); end if;
      RETOUR_AU_PORT;
      CONTROLE( "UNE LISTE DE CHAINES ABSENTE", ECRAN => FALSE );
    exception
      when others => ECHEC( "UNE LISTE DE CHAINES ABSENTE : EXCEPTION" );
    end;
    LISTE_MODELE := -1;
    DETRUIT;

    CREE( GRAND, VISIBLE => FALSE ); RETOUR_AU_PORT;							--| UN DIALOGUE INVISIBLE : RIEN A L'ECRAN, ET SON
    POSE_TRACEUR( 7 );										--| ITEM UTILISATEUR N'EST PAS APPELE
    TRACES := 0;
    PHOTO( VU );
    VOULU := VU;
    DRAW_DIALOG( D );
    CONTROLE( "DIALOGUE INVISIBLE", ECRAN => FALSE );
    PHOTO( VU );
    VERIFIE( VU = VOULU and TRACES = 0, "UN DIALOGUE INVISIBLE EST TRACE" );
    SELECTIONNE( 5, 1, 3 );										--| SEL_I_TEXT OUVRE LE CHAMP D'UN DIALOGUE QUI N'A
    CONTROLE( "SEL_I_TEXT DANS UN DIALOGUE INVISIBLE", ECRAN => FALSE );					--| PAS RECU SON ACTIVATION (STANDARD FILE)
    SHOW_WINDOW( D.all.all.E.WIN );
    CONTROLE( "DIALOGUE MONTRE" );
    DETRUIT;

    T := MODELE_DE( PETIT, TITRE => 3, PROC => 0 );							--| UN DIALOGUE A TITRE : LA CHAINE 3 DE LA LISTE
    D := NEW_DIALOG( T );
    DLOGS.DISPOS_HANDLE( T );
    if D /= null then
      TITRE := ( others => '?' );
      GET_W_TITLE( D.all.all.E.WIN, TITRE );
      VERIFIE( TITRE = "ANNULER", "LE TITRE DU DIALOGUE EST " & LISIBLE( TITRE ) & ", ATTENDU ""ANNULER""" );
      DISPOSE_DIALOG( D );
    end if;
    D := null; RETOUR_AU_PORT; SERVIR;

    SET_DA_FONT( FONTS.STANDARD_FONT'POS( FONTS.GENEVA ) );							--| LA POLICE DES DIALOGUES
    POLICE := FONTS.STANDARD_FONT'POS( FONTS.GENEVA );
    CREE( GRAND );
    if D /= null then
      VERIFIE( GET_PORT.all.all.O.TX_FONT = POLICE, "SET_DA_FONT : LA POLICE DU PORT DU DIALOGUE EST" & SHORT'IMAGE( GET_PORT.all.all.O.TX_FONT ) );
      RETOUR_AU_PORT;
      CONTROLE( "SET_DA_FONT" );
    end if;
    DETRUIT;
    POLICE := 0;
    SET_DA_FONT( 0 );
  end CREATION;

--______________________________________________________________________________________________________________________
--  SCENE 2

  procedure TRACE is
    CLIP_AVANT, CLIP_APRES	: RGN_HDL			:= NEW_RGN;
    PARTIE		: constant RECT		:= ( ( H => 40, V => 30 ), ( H => 300, V => 190 ) );
    RGN			: RGN_HDL			:= NEW_RGN;
    LONGUE		: constant STRING( 1 .. 255 ) := ( others => 'm' );
    N			: NATURAL;
  begin
    SCENE( 2, "LE TRACE" );
    PARAMS( "^0", "^1", "^2", "^3" );
    CREE( GRAND ); RETOUR_AU_PORT;
    if D = null then return; end if;
    POSE_TRACEUR( 7 );
    TRACES := 0;
    CONTROLE( "LE DIALOGUE NEUF" );
    VERIFIE( TRACES >= 1 and TRACE_ITEM = 7 and TRACE_PORT_JUSTE,
      "L'ITEM UTILISATEUR EST TRACE" & NATURAL'IMAGE( TRACES ) & " FOIS, ITEM" & INTEGER'IMAGE( TRACE_ITEM ) & ", PORT " & BOOLEAN'IMAGE( TRACE_PORT_JUSTE ) );

    PARAMS( "zero", "un", "deux", "trois" );								--| PARAM_TEXT APRES LA CREATION : LE TEXTE SUIT AU TRACE
    RAFRAICHIT;
    CONTROLE( "PARAM_TEXT APRES LA CREATION DU DIALOGUE" );
    TEXTE_ITEM( 3, "A ^1 B ^0^0 C ^3^2 D ^5 E ^" );							--| LES PARAMETRES, TOUTES LES OCCURRENCES
    TEXTE_ITEM( 9, "^2 et ^2, puis ^^1 ; fin ^0" );
    TEXTE_ITEM( 5, "Pas ^0 ici" );									--| PAS DANS UN CHAMP DE SAISIE
    RAFRAICHIT;
    CONTROLE( "TEXTES AVEC ^0 A ^3" );
    PARAMS( "0", "Un parametre plus long que les autres", "", "^1" );						--| REMPLACES AU TRACE : LE TEXTE SUIT PARAM_TEXT,
    RAFRAICHIT;											--| ET UN PARAMETRE N'EST PAS RELU
    CONTROLE( "PARAM_TEXT CHANGE, DIALOGUE RETRACE" );
    PARAMS( LONGUE & "ET LA SUITE, AU-DELA DE 255 CARACTERES", LONGUE, "", "" );				--| 255 CARACTERES AU PLUS SONT GARDES
    TEXTE_ITEM( 9, "^0^1^0" );
    RAFRAICHIT;
    CONTROLE( "PARAMETRES DE 255 CARACTERES" );
    PARAMS( "zero", "un", "deux", "trois" );
    TEXTE_ITEM( 9, "Texte fixe" );
    RAFRAICHIT;
    CONTROLE( "RETOUR AUX PARAMETRES COURTS" );

    SERVIR;
    SET_PORT( PORT_OF( D.all.all.E.WIN ) );								--| LA DECOUPE DU PORT LIMITE LE TRACE ET RESTE
    ERASE_RECT( CONTENU );
    CLIP_RECT( PARTIE );
    GET_CLIP( CLIP_AVANT );
    SET_PORT( PORT_AVANT );
    TRACES := 0;
    DRAW_DIALOG( D );
    VERIFIE( GET_PORT = PORT_AVANT, "DRAW_DIALOG CHANGE LE PORT COURANT" );
    VERIFIE( TRACES = 1, "DRAW_DIALOG : L'ITEM UTILISATEUR EST TRACE" & NATURAL'IMAGE( TRACES ) & " FOIS" );
    SET_PORT( PORT_OF( D.all.all.E.WIN ) );
    GET_CLIP( CLIP_APRES );
    VERIFIE( EQUAL_RGN( CLIP_AVANT, CLIP_APRES ), "DRAW_DIALOG NE REND PAS LA DECOUPE DU PORT" );
    CLIP_RECT( GET_PORT.all.all.O.PORT_RECT );
    SET_PORT( PORT_AVANT );
    if not ECRAN_JUSTE( "DRAW_DIALOG, LA DECOUPE REDUITE", PARTIE ) then null; end if;

    SET_PORT( PORT_OF( D.all.all.E.WIN ) );								--| UPDATE_DIALOG : DANS LA REGION SEULEMENT
    ERASE_RECT( CONTENU );
    GET_CLIP( CLIP_AVANT );
    SET_PORT( PORT_AVANT );
    RECT_RGN( RGN, PARTIE );
    UPDATE_DIALOG( D, RGN );
    VERIFIE( GET_PORT = PORT_AVANT, "UPDATE_DIALOG CHANGE LE PORT COURANT" );
    SET_PORT( PORT_OF( D.all.all.E.WIN ) );
    GET_CLIP( CLIP_APRES );
    VERIFIE( EQUAL_RGN( CLIP_AVANT, CLIP_APRES ), "UPDATE_DIALOG NE REND PAS LA DECOUPE DU PORT" );
    SET_PORT( PORT_AVANT );
    if not ECRAN_JUSTE( "UPDATE_DIALOG", PARTIE ) then null; end if;
    RAFRAICHIT;
    CONTROLE( "APRES UPDATE_DIALOG" );

    SET_PORT( PORT_OF( D.all.all.E.WIN ) );								--| LA PLUME DU PORT DU DIALOGUE EST RENDUE
    PEN_SIZE( 2, 5 );
    SET_PORT( PORT_AVANT );
    DRAW_DIALOG( D );
    SET_PORT( PORT_OF( D.all.all.E.WIN ) );
    VERIFIE( GET_PEN_STATE.PN_SIZE = ( H => 2, V => 5 ), "DRAW_DIALOG NE REND PAS LA PLUME DU PORT" );
    PEN_NORMAL;
    SET_PORT( PORT_AVANT );
    CONTROLE( "LA PLUME DU PORT" );

    N := 0;											--| LA MEMOIRE NE BAISSE PAS AU FIL DES TRACES
    for K in 1 .. 3 loop DRAW_DIALOG( D ); end loop;
    N := NATURAL( FREE_MEM );
    for K in 1 .. 20 loop DRAW_DIALOG( D ); end loop;
    VERIFIE( NATURAL( FREE_MEM ) = N, "VINGT DRAW_DIALOG :" & INTEGER'IMAGE( N - NATURAL( FREE_MEM ) ) & " OCTETS PERDUS" );
    CONTROLE( "APRES VINGT DRAW_DIALOG" );
    DISPOSE_RGN( RGN ); DISPOSE_RGN( CLIP_AVANT ); DISPOSE_RGN( CLIP_APRES );
    DETRUIT;
  end TRACE;

--______________________________________________________________________________________________________________________
--  SCENE 3

  procedure LES_ITEMS is
    LONG_TEXTE		: STRING( 1 .. 300 );
    SCRAP			: NATURAL;
  begin
    SCENE( 3, "LES ITEMS" );
    PARAMS( "^0", "^1", "^2", "^3" );									--| DES PARAMETRES SANS EFFET : PARAM_TEXT EST ESSAYE A LA SCENE 2
    CREE( GRAND ); RETOUR_AU_PORT;
    if D = null then return; end if;
    POSE_TRACEUR( 7 );
    CONTROLE( "LE DIALOGUE NEUF" );

    for I in 1 .. NB loop										--| FIND_D_ITEM
      VERIFIE( FIND_D_ITEM( CENTRE( I ), D ) = ITEM_ID( I ), "FIND_D_ITEM AU MILIEU DE L'ITEM " & IMG( I ) & " REND"
        & ITEM_ID'IMAGE( FIND_D_ITEM( CENTRE( I ), D ) ) );
    end loop;
    VERIFIE( FIND_D_ITEM( ( H => 398, V => 2 ), D ) = 0, "FIND_D_ITEM HORS DES ITEMS REND UN ITEM" );

    for I in 1 .. NB loop										--| CACHER PUIS MONTRER CHAQUE ITEM
      CACHE_ITEM( I );
      if not CONTROLE( "HIDE_D_ITEM( " & IMG( I ) & " )" ) then RAFRAICHIT; SERVIR; end if;
      VERIFIE( FIND_D_ITEM( CENTRE( I ), D ) = 0, "FIND_D_ITEM TROUVE L'ITEM CACHE " & IMG( I ) );
      CACHE_ITEM( I );
      CONTROLE( "HIDE_D_ITEM( " & IMG( I ) & " ) DEUX FOIS" );
      MONTRE_ITEM( I );
      if not CONTROLE( "SHOW_D_ITEM( " & IMG( I ) & " )" ) then RAFRAICHIT; SERVIR; end if;
      MONTRE_ITEM( I );
      CONTROLE( "SHOW_D_ITEM( " & IMG( I ) & " ) DEUX FOIS" );
    end loop;
    CACHE_ITEM( 5 ); CACHE_ITEM( 4 );									--| PLUS DE CHAMP VISIBLE : PLUS DE CHAMP COURANT
    CONTROLE( "LES DEUX CHAMPS CACHES" );
    FRAPPE( 'a', "UNE TOUCHE SANS CHAMP" );
    MONTRE_ITEM( 4 ); MONTRE_ITEM( 5 );
    CONTROLE( "LES DEUX CHAMPS MONTRES" );

    TEXTE_ITEM( 3, "Un texte fixe change par SET_I_TEXT, assez long pour tenir sur deux lignes de la boite" );
    CONTROLE( "SET_I_TEXT D'UN TEXTE FIXE, TRACE AUSSITOT", SERVI => FALSE );
    TEXTE_ITEM( 3, "" );
    CONTROLE( "SET_I_TEXT D'UN TEXTE VIDE", SERVI => FALSE );
    for K in LONG_TEXTE'RANGE loop LONG_TEXTE( K ) := CHARACTER'VAL( 97 + K mod 26 ); end loop;
    TEXTE_ITEM( 9, LONG_TEXTE );
    CONTROLE( "SET_I_TEXT DE 300 CARACTERES", SERVI => FALSE );
    TEXTE_ITEM( 9, "Court" );
    TEXTE_ITEM( NATURAL( COURANT ), "Le champ courant" );
    CONTROLE( "SET_I_TEXT DU CHAMP COURANT", SERVI => FALSE );
    TEXTE_ITEM( 5, "L'autre champ" );
    CONTROLE( "SET_I_TEXT DE L'AUTRE CHAMP", SERVI => FALSE );
    CACHE_ITEM( 9 );
    TEXTE_ITEM( 9, "Texte d'un item cache" );
    CONTROLE( "SET_I_TEXT D'UN ITEM CACHE" );
    MONTRE_ITEM( 9 );
    CONTROLE( "L'ITEM MONTRE AVEC SON NOUVEAU TEXTE" );

    SELECTIONNE( 5, 2, 6 );										--| SEL_I_TEXT
    CONTROLE( "SEL_I_TEXT( 5, 2, 6 )" );
    SELECTIONNE( 5, 9, 4 );
    CONTROLE( "SEL_I_TEXT( 5, 9, 4 )" );
    SELECTIONNE( 4, 0, 1000 );
    CONTROLE( "SEL_I_TEXT( 4, 0, 1000 )" );
    SELECTIONNE( 3, 0, 2 );
    CONTROLE( "SEL_I_TEXT D'UN TEXTE FIXE" );
    SELECTIONNE( 1, 0, 2 );
    SELECTIONNE( 40, 0, 2 );
    CONTROLE( "SEL_I_TEXT D'UN BOUTON, D'UN ITEM HORS TABLE" );
    CACHE_ITEM( 5 );
    SELECTIONNE( 5, 0, 2 );
    CONTROLE( "SEL_I_TEXT D'UN CHAMP CACHE" );
    MONTRE_ITEM( 5 );

    SELECTIONNE( 4, 3, 8 );										--| COUPER, COPIER, COLLER, EFFACER
    DLG_COPY( D );
    CONTROLE( "DLG_COPY" );
    SCRAP := NATURAL( TE_GET_SCRAP_LENGTH );
    VERIFIE( SCRAP = 5, "DLG_COPY : LE PRESSE-PAPIERS A" & NATURAL'IMAGE( SCRAP ) & " CARACTERES, ATTENDU 5" );
    DLG_CUT( D );
    REMPLACE_SELECTION( "" );
    CONTROLE( "DLG_CUT" );
    SELECTIONNE( 5, 0, 0 );
    DLG_PASTE( D );
    REMPLACE_SELECTION( "champ" );
    CONTROLE( "DLG_PASTE" );
    SELECTIONNE( 5, 0, 2 );
    DLG_DELETE( D );
    REMPLACE_SELECTION( "" );
    CONTROLE( "DLG_DELETE" );

    SET_D_ITEM( D, 9, STATIC_TEXT, FALSE, POIGNEE( 9 ), BOITE( 70, 124, 380, 166 ) );				--| SET_D_ITEM : UNE AUTRE BOITE
    M( 9 ).ACTIF := FALSE; M( 9 ).BOITE := BOITE( 70, 124, 380, 166 );
    RAFRAICHIT;
    CONTROLE( "SET_D_ITEM : UN TEXTE DEPLACE" );
    SELECTIONNE( 4, 1, 2 );
    SET_D_ITEM( D, 4, STATIC_TEXT, FALSE, POIGNEE( 4 ), M( 4 ).BOITE );					--| LE CHAMP COURANT DEVIENT UN TEXTE FIXE : LE
    M( 4 ).GENRE := STATIC_TEXT;									--| CHAMP SUIVANT DEVIENT COURANT
    DEVIENT_COURANT( SUIVANT( 4 ) );
    RAFRAICHIT;
    CONTROLE( "SET_D_ITEM : LE CHAMP COURANT DEVIENT UN TEXTE FIXE" );
    SET_D_ITEM( D, 5, EDIT_TEXT, TRUE, POIGNEE( 5 ), BOITE( 70, 92, 240, 108 ) );				--| LE CHAMP COURANT DEPLACE
    M( 5 ).BOITE := BOITE( 70, 92, 240, 108 );
    RAFRAICHIT;
    CONTROLE( "SET_D_ITEM : LE CHAMP COURANT DEPLACE" );
    DETRUIT;
  end LES_ITEMS;

--______________________________________________________________________________________________________________________
--  SCENE 4

  procedure EVENEMENTS is
    AUTRE			: WINDOW;
    E			: EVENT_RECORD;
    AV			: NATURAL;
  begin
    SCENE( 4, "DIALOG_SELECT ET IS_DIALOG_EVENT" );
    PARAMS( "^0", "^1", "^2", "^3" );									--| DES PARAMETRES SANS EFFET : PARAM_TEXT EST ESSAYE A LA SCENE 2
    ERROR_SOUND( SON'ADDRESS );
    CREE( GRAND ); RETOUR_AU_PORT;
    if D = null then return; end if;
    POSE_TRACEUR( 7 );
    CONTROLE( "LE DIALOGUE NEUF" );

    FRAPPE( 'a', "UNE TOUCHE DANS LE CHAMP 4 (INACTIF)" );							--| LA FRAPPE
    FRAPPE( 'b', "UNE TOUCHE DANS LE CHAMP 4 (INACTIF)" );
    CONTROLE( "DEUX TOUCHES DANS LE CHAMP 4", SERVI => FALSE );
    FRAPPE( 'q', "UNE TOUCHE AVEC COMMANDE", CMD => TRUE );
    CONTROLE( "UNE TOUCHE AVEC COMMANDE" );
    FRAPPE( ASCII.HT, "TAB" );
    CONTROLE( "TAB : LE CHAMP 5", SERVI => FALSE );
    FRAPPE( 'c', "UNE TOUCHE DANS LE CHAMP 5 (ACTIF)" );
    FRAPPE( 'd', "UNE TOUCHE REPETEE", QUOI => AUTO_KEY );
    FRAPPE( ASCII.BS, "RETOUR ARRIERE" );
    CONTROLE( "TOUCHES DANS LE CHAMP 5", SERVI => FALSE );
    FRAPPE( ASCII.HT, "TAB" );
    CONTROLE( "TAB : RETOUR AU CHAMP 4", SERVI => FALSE );
    CACHE_ITEM( 5 );
    FRAPPE( 'g', "UNE TOUCHE AVANT TAB" );
    FRAPPE( ASCII.HT, "TAB, UN SEUL CHAMP VISIBLE" );							--| TOUT LE CHAMP EST SELECTIONNE
    CONTROLE( "TAB, UN SEUL CHAMP VISIBLE" );
    MONTRE_ITEM( 5 );
    CONTROLE( "LE CHAMP 5 MONTRE" );

    for I in 1 .. NB loop										--| LES CLICS (LE BOUTON DE LA SOURIS N'EST PAS
      if not CLIQUE( I, "CLIC SUR L'ITEM " & IMG( I ) ) then null; end if;					--| ENFONCE)
      if not CONTROLE( "CLIC SUR L'ITEM " & IMG( I ) ) then RAFRAICHIT; end if;
    end loop;
    FRAPPE( 'e', "UNE TOUCHE APRES UN CLIC SUR UN AUTRE ITEM" );						--| LE CHAMP EST RESTE OUVERT
    CONTROLE( "UNE TOUCHE APRES LES CLICS" );
    SET_PORT( PORT_AVANT );
    AV := SONS;
    ENVOIE( EVT_CLIC( ( H => -200, V => 300 ) ), FALSE, 0, "CLIC HORS DU DIALOGUE" );
    VERIFIE( SONS = AV, "DIALOG_SELECT SONNE POUR UN CLIC HORS DU DIALOGUE" );
    ENVOIE( EVT_CLIC( ( H => 398, V => 2 ) ), FALSE, 0, "CLIC HORS DES ITEMS" );
    CACHE_ITEM( 9 );
    ENVOIE( EVT_CLIC( ( H => 200, V => 140 ) ), FALSE, 0, "CLIC A LA PLACE D'UN ITEM CACHE" );
    MONTRE_ITEM( 9 );
    CONTROLE( "CLICS HORS DES ITEMS" );

    AUTRE := NEW_WINDOW( ( ( H => 20, V => 500 ), ( H => 220, V => 600 ) ), "Autre", TRUE, 0, D.all.all.E.WIN );	--| DERRIERE LE DIALOGUE
    RETOUR_AU_PORT;
    CONTROLE( "UNE AUTRE FENETRE DERRIERE" );
    ENVOIE( EVT_ACTIVATION( AUTRE, FALSE ), FALSE, 0, "DESACTIVATION D'UNE AUTRE FENETRE" );			--| L'ACTIVATION D'UNE AUTRE FENETRE NE
    CONTROLE( "DESACTIVATION D'UNE AUTRE FENETRE" );							--| REGARDE PAS LE DIALOGUE
    ENVOIE( EVT_ACTIVATION( D.all.all.E.WIN, FALSE ), FALSE, 0, "DESACTIVATION DU DIALOGUE" );
    OUVERT := FALSE;
    CONTROLE( "DESACTIVATION DU DIALOGUE" );
    FRAPPE( 'f', "UNE TOUCHE, DIALOGUE DESACTIVE" );
    CONTROLE( "UNE TOUCHE, DIALOGUE DESACTIVE" );
    ENVOIE( EVT_ACTIVATION( AUTRE, TRUE ), FALSE, 0, "ACTIVATION D'UNE AUTRE FENETRE" );
    CONTROLE( "ACTIVATION D'UNE AUTRE FENETRE" );
    ENVOIE( EVT_ACTIVATION( D.all.all.E.WIN, TRUE ), FALSE, 0, "ACTIVATION DU DIALOGUE" );
    OUVERT := TRUE;
    CONTROLE( "ACTIVATION DU DIALOGUE" );

    E := EVT_TOUCHE( 'a' );										--| IS_DIALOG_EVENT
    VERIFIE( IS_DIALOG_EVENT( E ), "IS_DIALOG_EVENT : UNE TOUCHE, LE DIALOGUE DEVANT" );
    VERIFIE( IS_DIALOG_EVENT( EVT_CLIC( ( H => 200, V => 100 ) ) ), "IS_DIALOG_EVENT : UN CLIC DANS LE DIALOGUE" );
    VERIFIE( not IS_DIALOG_EVENT( EVT_CLIC( ( H => -200, V => 350 ) ) ), "IS_DIALOG_EVENT : UN CLIC DANS UNE AUTRE FENETRE" );
    VERIFIE( not IS_DIALOG_EVENT( EVT_CLIC( ( H => 500, V => -150 ) ) ), "IS_DIALOG_EVENT : UN CLIC HORS DES FENETRES" );
    VERIFIE( IS_DIALOG_EVENT( EVT_ACTIVATION( D.all.all.E.WIN, TRUE ) ), "IS_DIALOG_EVENT : L'ACTIVATION DU DIALOGUE" );
    VERIFIE( not IS_DIALOG_EVENT( EVT_ACTIVATION( AUTRE, TRUE ) ), "IS_DIALOG_EVENT : L'ACTIVATION D'UNE AUTRE FENETRE" );
    SELECT_WINDOW( AUTRE );										--| LE DIALOGUE N'EST PLUS DEVANT (SELECT_WINDOW
    RETOUR_AU_PORT;											--| CHANGE LE PORT COURANT)
    SERVIR;
    VERIFIE( not IS_DIALOG_EVENT( E ), "IS_DIALOG_EVENT : UNE TOUCHE, UNE AUTRE FENETRE DEVANT" );
    VERIFIE( IS_DIALOG_EVENT( EVT_ACTIVATION( D.all.all.E.WIN, FALSE ) ), "IS_DIALOG_EVENT : LA DESACTIVATION DU DIALOGUE DE DERRIERE" );
    E := ( WHAT => UPDATE_EVENT, VALUE => 0, MESSAGE => EN_POIGNEE( D.all.all.E.WIN ), TIME => CALENDAR.CLOCK, WHERE => ( H => 0, V => 0 ),
      MODIF => ( others => FALSE ) );
    VERIFIE( IS_DIALOG_EVENT( E ), "IS_DIALOG_EVENT : LA MISE A JOUR DU DIALOGUE DE DERRIERE" );
    CONTROLE( "UNE AUTRE FENETRE DEVANT", ECRAN => FALSE );
    CACHE_ITEM( 4 ); CACHE_ITEM( 5 );									--| UN CHAMP MONTRE DEVIENT COURANT, MAIS NE S'OUVRE
    MONTRE_ITEM( 5 );										--| PAS DANS UNE FENETRE INACTIVE
    CONTROLE( "UN CHAMP MONTRE, LA FENETRE INACTIVE", ECRAN => FALSE );
    MONTRE_ITEM( 4 );
    SELECT_WINDOW( D.all.all.E.WIN );
    RETOUR_AU_PORT;
    CONTROLE( "LE DIALOGUE REVENU DEVANT" );
    DISPOSE_WINDOW( AUTRE );
    RETOUR_AU_PORT;
    CONTROLE( "L'AUTRE FENETRE DETRUITE" );
    DETRUIT;
  end EVENEMENTS;

--______________________________________________________________________________________________________________________
--  SCENE 5

  procedure POSTE ( C :CHARACTER; QUOI :EVENT_TYPE := KEY_DOWN ) is
  begin
    POST_EVENT( QUOI, CHARACTER'POS( C ), null );
  end POSTE;

  procedure FILTRE_GARDE ( LE_D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is
    procedure STANDARD_FILTRE ( LE_D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );
    pragma INTERFACE( ADA, STANDARD_FILTRE );
    for STANDARD_FILTRE use at STD_FILTER_PROC;
  begin												--| LE FILTRE STANDARD, ET UNE GARDE : L'ITEM 99
    APPELS := APPELS + 1;										--| APRES HUIT SECONDES ; "!" EST AVALE (TRAITE,
    if CALENDAR.">"( CALENDAR.CLOCK, LIMITE_MODAL ) then							--| SANS ITEM), "?" REND L'ITEM 7
      ITEM_HIT := 99; GOT := TRUE;
      return;
    end if;
    if EVT.WHAT = KEY_DOWN and then EVT.VALUE mod 256 = CHARACTER'POS( '!' ) then
      ITEM_HIT := 0; GOT := TRUE;
      return;
    end if;
    if EVT.WHAT = KEY_DOWN and then EVT.VALUE mod 256 = CHARACTER'POS( '?' ) then
      ITEM_HIT := 7; GOT := TRUE;
      return;
    end if;
    STANDARD_FILTRE( LE_D, EVT, ITEM_HIT, GOT );
  end FILTRE_GARDE;

  procedure FILTRE_ALERTE ( LE_D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is
    procedure STANDARD_FILTRE ( LE_D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );
    pragma INTERFACE( ADA, STANDARD_FILTRE );
    for STANDARD_FILTRE use at STD_FILTER_PROC;
  begin												--| PENDANT L'ALERTE : L'ECRAN CONTRE LE MODELE,
    APPELS := APPELS + 1;										--| PUIS TOUT LE CONTENU EFFACE ET A REFAIRE,
    if CALENDAR.">"( CALENDAR.CLOCK, LIMITE_MODAL ) then							--| L'ECRAN ENCORE, PUIS LA TOUCHE QUI FERME
      ITEM_HIT := 99; GOT := TRUE;
      return;
    end if;
    if EVT.WHAT = NULL_EVENT then NULS := NULS + 1; else NULS := 0; end if;
    if NULS >= 3 then
      NULS := 0;
      D := LE_D;
      if PHASE = 0 then
        VERIFIE( VISIBLE( D.all.all.E.WIN ), OU_ALERTE( 1 .. L_OU ) & " : LA FENETRE DE L'ALERTE N'EST PAS VISIBLE" );
        if not ECRAN_JUSTE( OU_ALERTE( 1 .. L_OU ) & ", TRACEE", ZONE_DIALOGUE ) then null; end if;
        RAFRAICHIT;
        PHASE := 1;
      elsif PHASE = 1 then
        if not ECRAN_JUSTE( OU_ALERTE( 1 .. L_OU ) & ", RETRACEE", ZONE_DIALOGUE ) then null; end if;
        POSTE( TOUCHE_FIN );
        PHASE := 2;
      end if;
    end if;
    STANDARD_FILTRE( LE_D, EVT, ITEM_HIT, GOT );
  end FILTRE_ALERTE;

  procedure FILTRE_PRESSE ( LE_D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is
  begin												--| REND L'ITEM 1 AU PREMIER EVENEMENT
    APPELS := APPELS + 1;
    ITEM_HIT := 1; GOT := TRUE;
  end FILTRE_PRESSE;

  function  NOMBRE ( V :SHORT ) return STRING is
  begin
    return " " & IMG( LONG( V ) );
  end NOMBRE;

  function  CLIC_SUR ( I :POSITIVE; A_DROITE, A_GAUCHE :BOOLEAN := FALSE ) return STRING is			--| LE PAS "C X Y" : UN CLIC AU MILIEU DE L'ITEM
    C			: POINT			:= CENTRE( I );					--| (OU PRES DE SON BORD DROIT, OU GAUCHE)
  begin
    if A_DROITE then C.H := M( I ).BOITE.BOT_RIGHT.H - 4; end if;
    if A_GAUCHE then C.H := M( I ).BOITE.TOP_LEFT.H + 1; end if;
    return " C" & NOMBRE( ORIGINE.H + C.H ) & NOMBRE( ORIGINE.V + C.V );
  end CLIC_SUR;

  procedure MODAL ( PAS :STRING; ATTENDU :ITEM_ID; OU :STRING; FILTRE :ADDRESS := NULL_ADDRESS; DIRECT :BOOLEAN := FALSE; NUL :BOOLEAN := FALSE ) is
    R			: ITEM_ID			:= 98;						--| MODAL_DIALOG, LE SCRIPT JOUANT LES PAS
  begin
    if PAS /= "" then
      NA := NA + 1;
      DIT( "ACTION " & IMG( NA ) & PAS );
    end if;
    LIMITE_MODAL := CALENDAR."+"( CALENDAR.CLOCK, 8.0 );
    begin
      if DIRECT then
        R := MODAL_DIALOG( D );
      elsif NUL then
        R := MODAL_DIALOG( D, NULL_ADDRESS );
      elsif FILTRE = NULL_ADDRESS then
        R := MODAL_DIALOG( D, FILTRE_GARDE'ADDRESS );
      else
        R := MODAL_DIALOG( D, FILTRE );
      end if;
    exception
      when others => ECHEC( OU & " : EXCEPTION DANS MODAL_DIALOG" );
    end;
    if R /= ATTENDU then
      ECHEC( OU & " : MODAL_DIALOG REND" & ITEM_ID'IMAGE( R ) & ", ATTENDU" & ITEM_ID'IMAGE( ATTENDU ) );
    end if;
    VERIFIE( GLOBALES.GLOBS( GADR( CUR_TSK ) ).all.EN_DIALOGUE = 0, OU & " : EN_DIALOGUE N'EST PAS REVENU A 0" );
    if PAS /= "" then delay 1.2; end if;								--| LE SCRIPT RANGE LE POINTEUR
    SERVIR;
  end MODAL;

  procedure POINT_D_INSERTION ( OU :STRING ) is								--| LE MODELE PREND LE POINT D'INSERTION QUE LE
  begin												--| CLIC A POSE
    if TE_RECS."/="( D.all.all.E.TEXT_H, null ) then
      SD := NATURAL( D.all.all.E.TEXT_H.all.all.E.SEL_START );
      SF := NATURAL( D.all.all.E.TEXT_H.all.all.E.SEL_END );
      VERIFIE( SD = SF, OU & " : LE CLIC DANS UN CHAMP LAISSE UNE SELECTION" );
    end if;
  end POINT_D_INSERTION;

  procedure MODAL_ET_SOURIS is
    AV			: NATURAL;
    C1, C2		: CONTROL;
  begin
    SCENE( 5, "MODAL_DIALOG, LA SOURIS ET LE CLAVIER" );
    PARAMS( "^0", "^1", "^2", "^3" );									--| DES PARAMETRES SANS EFFET : PARAM_TEXT EST ESSAYE A LA SCENE 2
    ERROR_SOUND( SON'ADDRESS );
    CREE( GRAND ); RETOUR_AU_PORT;
    if D = null then return; end if;
    POSE_TRACEUR( 7 );
    CONTROLE( "LE DIALOGUE NEUF" );
    C1 := EN_CONTROLE( POIGNEE( 1 ) ); C2 := EN_CONTROLE( POIGNEE( 2 ) );

    POSTE( ASCII.CR );										--| LES TOUCHES DU FILTRE STANDARD
    MODAL( "", 1, "RETOUR", DIRECT => TRUE );
    POSTE( ASCII.CR );
    MODAL( "", 1, "RETOUR, FILTRE NUL", NUL => TRUE );
    POSTE( ASCII.ETX );
    MODAL( "", 1, "ENTREE" );
    POSTE( ASCII.ESC );
    MODAL( "", 2, "ECHAP" );
    MODAL( " K alt+period", 2, "COMMANDE-POINT" );
    CONTROLE( "RETOUR, ENTREE, ECHAP, COMMANDE-POINT" );

    POSTE( 'a' ); POSTE( '.' ); POSTE( ASCII.CR );							--| LA FRAPPE DANS UN CHAMP INACTIF NE FAIT PAS
    REMPLACE_SELECTION( "a." );									--| REVENIR ; LE POINT SANS COMMANDE EST FRAPPE
    MODAL( "", 1, "DEUX TOUCHES DANS LE CHAMP 4 PUIS RETOUR" );
    CONTROLE( "DEUX TOUCHES DANS LE CHAMP 4" );
    POSTE( ASCII.HT ); POSTE( 'x' );									--| TAB, PUIS UNE TOUCHE DANS UN CHAMP ACTIF
    DEVIENT_COURANT( 5 ); REMPLACE_SELECTION( "x" );
    MODAL( "", 5, "TAB PUIS UNE TOUCHE DANS LE CHAMP 5" );
    CONTROLE( "TAB PUIS UNE TOUCHE DANS LE CHAMP 5" );
    POSTE( 'w', AUTO_KEY );
    REMPLACE_SELECTION( "w" );
    MODAL( "", 5, "UNE TOUCHE REPETEE DANS LE CHAMP 5" );
    CONTROLE( "UNE TOUCHE REPETEE DANS LE CHAMP 5" );
    DEVIENT_COURANT( 4 ); REMPLACE_SELECTION( "u" );							--| COMMANDE-Q N'EST PAS FRAPPE DANS LE CHAMP
    MODAL( " K alt+q K Tab K u K Return", 1, "COMMANDE-Q, TAB, U, RETOUR" );
    CONTROLE( "COMMANDE-Q, TAB, U, RETOUR" );

    POSTE( '!' ); POSTE( ASCII.CR );									--| LE FILTRE DE L'APPLICATION
    MODAL( "", 1, "UNE TOUCHE AVALEE PAR LE FILTRE, PUIS RETOUR" );
    POSTE( '?' );
    MODAL( "", 7, "UN ITEM RENDU PAR LE FILTRE" );
    CONTROLE( "LE FILTRE DE L'APPLICATION" );

    MODAL( CLIC_SUR( 1 ), 1, "CLIC SUR OK" );								--| LES CLICS
    MODAL( CLIC_SUR( 2 ), 2, "CLIC SUR ANNULER" );
    MODAL( CLIC_SUR( 8 ), 8, "CLIC SUR LA CASE" );
    VERIFIE( GET_CTL_VALUE( EN_CONTROLE( POIGNEE( 8 ) ) ) = 0, "LE CLIC SUR LA CASE CHANGE SA VALEUR" );
    MODAL( CLIC_SUR( 10 ) & " K Return", 1, "CLIC SUR LE BOUTON RADIO (ITEM INACTIF) PUIS RETOUR" );
    MODAL( CLIC_SUR( 9 ), 9, "CLIC SUR UN TEXTE FIXE ACTIF" );
    MODAL( CLIC_SUR( 3 ) & " K Escape", 2, "CLIC SUR UN TEXTE FIXE INACTIF PUIS ECHAP" );
    MODAL( CLIC_SUR( 6 ), 6, "CLIC SUR L'ICONE" );
    MODAL( CLIC_SUR( 7 ), 7, "CLIC SUR L'ITEM UTILISATEUR" );
    MODAL( CLIC_SUR( 12 ) & " K Return", 1, "CLIC SUR UN CONTROLE ABSENT PUIS RETOUR" );
    CONTROLE( "LES CLICS" );
    COURANT := 5; OUVERT := TRUE;
    MODAL( CLIC_SUR( 5, A_DROITE => TRUE ), 5, "CLIC DANS LE CHAMP 5 (ACTIF)" );
    POINT_D_INSERTION( "CLIC DANS LE CHAMP 5" );
    VERIFIE( SD = M( 5 ).LEN, "CLIC A DROITE DU TEXTE DU CHAMP 5 : LE POINT D'INSERTION EST EN" & NATURAL'IMAGE( SD ) );
    CONTROLE( "CLIC DANS LE CHAMP 5" );
    COURANT := 4;
    MODAL( CLIC_SUR( 4, A_GAUCHE => TRUE ) & " K Return", 1, "CLIC DANS LE CHAMP 4 (INACTIF) PUIS RETOUR" );
    POINT_D_INSERTION( "CLIC DANS LE CHAMP 4" );
    VERIFIE( SD = 0, "CLIC A GAUCHE DU TEXTE DU CHAMP 4 : LE POINT D'INSERTION EST EN" & NATURAL'IMAGE( SD ) );
    CONTROLE( "CLIC DANS LE CHAMP 4" );
    MODAL( CLIC_SUR( 9 ) , 9, "CLIC SUR UN TEXTE FIXE" );							--| LE CHAMP RESTE OUVERT APRES UN CLIC AILLEURS
    POSTE( 'v' ); POSTE( ASCII.CR );
    REMPLACE_SELECTION( "v" );
    MODAL( "", 1, "UNE TOUCHE APRES UN CLIC SUR UN AUTRE ITEM" );
    CONTROLE( "UNE TOUCHE APRES UN CLIC SUR UN AUTRE ITEM" );

    AV := SONS; DERNIER_SON := -1;									--| UN CLIC HORS DU DIALOGUE : LE SON 1
    MODAL( " C 150 600 K Return", 1, "CLIC HORS DU DIALOGUE PUIS RETOUR" );
    VERIFIE( SONS = AV + 1 and DERNIER_SON = 1, "CLIC HORS DU DIALOGUE :" & NATURAL'IMAGE( SONS - AV ) & " SON(S), LE DERNIER" & INTEGER'IMAGE( DERNIER_SON ) );
    ERROR_SOUND( NULL_ADDRESS );									--| PAS DE PROCEDURE DE SON : LE SILENCE
    AV := SONS;
    MODAL( " C 150 600 K Return", 1, "CLIC HORS DU DIALOGUE, SANS PROCEDURE DE SON" );
    VERIFIE( SONS = AV, "ERROR_SOUND( NULL_ADDRESS ) : LA PROCEDURE DE SON EST ENCORE APPELEE" );
    ERROR_SOUND( SON'ADDRESS );

    HILITE_CONTROL( C1, INACTIVE );									--| RETOUR ET ECHAP : UN BOUTON ACTIF SEULEMENT
    POSTE( ASCII.CR ); POSTE( ASCII.ESC );
    MODAL( "", 2, "RETOUR (OK GRISE) PUIS ECHAP" );
    MODAL( CLIC_SUR( 1 ) & " K Escape", 2, "CLIC SUR OK GRISE PUIS ECHAP" );
    HILITE_CONTROL( C1, NOTHING );
    HILITE_CONTROL( C2, INACTIVE );
    POSTE( ASCII.ESC ); POSTE( ASCII.CR );
    MODAL( "", 1, "ECHAP (ANNULER GRISE) PUIS RETOUR" );
    HILITE_CONTROL( C2, NOTHING );
    SET_D_ITEM( D, 1, BUTTON, FALSE, POIGNEE( 1 ), M( 1 ).BOITE ); M( 1 ).ACTIF := FALSE;
    POSTE( ASCII.CR ); POSTE( ASCII.ESC );
    MODAL( "", 2, "RETOUR (ITEM OK INACTIF) PUIS ECHAP" );
    SET_D_ITEM( D, 1, BUTTON, TRUE, POIGNEE( 1 ), M( 1 ).BOITE ); M( 1 ).ACTIF := TRUE;
    SET_D_ITEM( D, 2, STATIC_TEXT, TRUE, POIGNEE( 9 ), M( 2 ).BOITE );					--| L'ITEM 2 N'EST PLUS UN BOUTON
    POSTE( ASCII.ESC ); POSTE( ASCII.CR );
    MODAL( "", 1, "ECHAP (L'ITEM 2 N'EST PAS UN BOUTON) PUIS RETOUR" );
    SET_D_ITEM( D, 2, BUTTON, TRUE, EN_POIGNEE( C2 ), M( 2 ).BOITE );
    CONTROLE( "LA FIN DE LA SCENE" );									--| AUCUNE DE CES TOUCHES N'A ETE FRAPPEE DANS LE CHAMP
    DETRUIT;
  end MODAL_ET_SOURIS;

  procedure ALERTE ( ID :SHORT; GENRE :NATURAL; L :DESCS; ATTENDU, DEFAUT :ITEM_ID; BOITE :BOOLEAN; SON_ATTENDU :INTEGER;
        STADE :SHORT; OU :STRING; TOUCHE :CHARACTER := ASCII.CR; FILTRE :ADDRESS := NULL_ADDRESS ) is
    R			: ITEM_ID			:= 98;						--| GENRE : 0 ALERT, 1 STOP_ALERT, 2 NOTE_ALERT,
    AV			: constant NATURAL		:= SONS;						--| 3 CAUTION_ALERT
    F			: ADDRESS			:= FILTRE;
  begin
    MODELE_SELON( L );
    ANNEAU := DEFAUT;
    AVEC_ICONE := GENRE /= 0;
    case GENRE is
      when 1 => ICONE_ALERTE := TOOL_UTILS.ALERT_ICON_ID;
      when 2 => ICONE_ALERTE := TOOL_UTILS.NOTE_ICON_ID;
      when others => ICONE_ALERTE := TOOL_UTILS.CAUTION_ICON_ID;
    end case;
    PHASE := 0; NULS := 0; APPELS := 0; DERNIER_SON := -1; TOUCHE_FIN := TOUCHE;
    L_OU := OU'LENGTH; OU_ALERTE( 1 .. L_OU ) := OU;
    LIMITE_MODAL := CALENDAR."+"( CALENDAR.CLOCK, 10.0 );
    if F = NULL_ADDRESS then F := FILTRE_ALERTE'ADDRESS; end if;
    SET_PORT( PORT_MODELE );										--| UN AUTRE PORT COURANT : IL EST RENDU
    begin
      case GENRE is
        when 0 => R := ALERT( ID, F );
        when 1 => R := STOP_ALERT( ID, F );
        when 2 => R := NOTE_ALERT( ID, F );
        when others => R := CAUTION_ALERT( ID, F );
      end case;
    exception
      when others => ECHEC( OU & " : EXCEPTION" );
    end;
    D := null;
    VERIFIE( R = ATTENDU, OU & " : L'ALERTE REND" & ITEM_ID'IMAGE( R ) & ", ATTENDU" & ITEM_ID'IMAGE( ATTENDU ) );
    VERIFIE( SONS = AV + 1 and DERNIER_SON = SON_ATTENDU, OU & " :" & NATURAL'IMAGE( SONS - AV ) & " SON(S), LE DERNIER" & INTEGER'IMAGE( DERNIER_SON )
      & ", ATTENDU LE SON" & INTEGER'IMAGE( SON_ATTENDU ) );
    VERIFIE( GET_ALRT_STAGE = STADE, OU & " : GET_ALRT_STAGE REND" & SHORT'IMAGE( GET_ALRT_STAGE ) & ", ATTENDU" & SHORT'IMAGE( STADE ) );
    if not BOITE then
      VERIFIE( APPELS = 0, OU & " : UNE BOITE EST MONTREE A UN STADE QUI N'EN A PAS" );
    elsif FILTRE = NULL_ADDRESS then
      VERIFIE( PHASE = 2, OU & " : L'ALERTE N'A PAS ETE VUE DEUX FOIS A L'ECRAN (PHASE" & NATURAL'IMAGE( PHASE ) & ")" );
    end if;
    VERIFIE( GET_PORT = PORT_MODELE, OU & " : LE PORT COURANT N'EST PAS RENDU" );
    VERIFIE( FRONT_WINDOW = NO_WINDOW, OU & " : UNE FENETRE RESTE" );
    ANNEAU := 0; AVEC_ICONE := FALSE;
    RETOUR_AU_PORT;
    SERVIR;
  end ALERTE;

  procedure ALERTES is
    L0			: SBYTES;
    I			: ITEM_ID;
    AV			: NATURAL;
  begin
    SCENE( 6, "LES ALERTES" );
    ERROR_SOUND( SON'ADDRESS );
    RESET_ALRT_STAGE;
    VERIFIE( GET_ALRT_STAGE = -1, "RESET_ALRT_STAGE : GET_ALRT_STAGE REND" & SHORT'IMAGE( GET_ALRT_STAGE ) );
    PARAMS( "Une alerte de la ROM, avec un texte assez long pour tenir sur deux lignes.", "", "", "" );
    ORIGINE := ( H => 325, V => 200 ); ZONE_DIALOGUE := ( ( H => 0, V => 0 ), ( H => 374, V => 108 ) );
    ALERTE( -1, 0, ROM_1, 1, 1, TRUE, 1, 0, "ALERT( -1 )" );
    ALERTE( -1, 1, ROM_1, 1, 1, TRUE, 1, 1, "STOP_ALERT( -1 )" );
    ALERTE( -1, 2, ROM_1, 1, 1, TRUE, 1, 2, "NOTE_ALERT( -1 )" );
    ALERTE( -1, 3, ROM_1, 1, 1, TRUE, 1, 3, "CAUTION_ALERT( -1 )" );
    L0 := FREE_MEM;
    ALERTE( -1, 3, ROM_1, 1, 1, TRUE, 1, 3, "CAUTION_ALERT( -1 ), CINQUIEME FOIS" );
    VERIFIE( FREE_MEM = L0, "UNE ALERTE : " & IMG( LONG( L0 - FREE_MEM ) ) & " OCTETS PERDUS" );
    RESET_ALRT_STAGE;
    ALERTE( -1, 0, ROM_1, 1, 1, TRUE, 1, 0, "ALERT( -1 ) APRES RESET_ALRT_STAGE" );
    ALERTE( -2, 0, ROM_1, 0, 0, FALSE, 0, 0, "ALERT( -2 ), SANS BOITE" );
    ALERTE( -1, 0, ROM_1, 1, 1, TRUE, 1, 0, "ALERT( -1 ) APRES UNE AUTRE" );
    APPELS := 0;
    ALERTE( -1, 0, ROM_1, 1, 0, TRUE, 1, 1, "ALERT( -1 ), UN FILTRE QUI REND L'ITEM 1", FILTRE => FILTRE_PRESSE'ADDRESS );
    VERIFIE( APPELS = 1, "LE FILTRE DONNE A L'ALERTE EST APPELE" & NATURAL'IMAGE( APPELS ) & " FOIS" );
    AV := SONS;
    begin
      I := ALERT( 4321 );
      VERIFIE( I = 0 and SONS = AV, "ALERT D'UN MODELE ABSENT REND" & ITEM_ID'IMAGE( I ) & " ET SONNE" & NATURAL'IMAGE( SONS - AV ) & " FOIS" );
    exception
      when others => ECHEC( "ALERT D'UN MODELE ABSENT : EXCEPTION" );
    end;

    ORIGINE := CADRE.TOP_LEFT; ZONE_DIALOGUE := CONTENU;
    if not AVEC_RESSOURCES then
      ECHEC( "LES MODELES D'ALERTE DU BANC N'ONT PAS PU ETRE MIS EN RESSOURCES" );
      return;
    end if;
    PARAMS( "Une alerte du banc ^1.", "a deux boutons", "", "" );						--| LES STADES DE L'ALERTE 1000 : (ANNULER, BOITE,
    ALERTE( 1000, 1, PETIT, 2, 2, TRUE, 2, 0, "STOP_ALERT( 1000 ), STADE 0" );					--| SON 2), (OK, BOITE, SON 1), (OK, PAS DE
    ALERTE( 1000, 0, PETIT, 1, 1, TRUE, 1, 1, "ALERT( 1000 ), STADE 1" );					--| BOITE, SON 3), (ANNULER, BOITE, SON 0)
    ALERTE( 1000, 0, PETIT, 0, 0, FALSE, 3, 2, "ALERT( 1000 ), STADE 2, SANS BOITE" );
    ALERTE( 1000, 3, PETIT, 2, 2, TRUE, 0, 3, "CAUTION_ALERT( 1000 ), STADE 3" );
    RESET_ALRT_STAGE;
    ALERTE( 1000, 2, PETIT, 2, 2, TRUE, 2, 0, "NOTE_ALERT( 1000 ), STADE 0 APRES RESET_ALRT_STAGE" );
    ALERTE( 1000, 0, PETIT, 2, 1, TRUE, 1, 1, "ALERT( 1000 ), STADE 1, FERMEE PAR ECHAP", TOUCHE => ASCII.ESC );
  end ALERTES;

--______________________________________________________________________________________________________________________
--  SCENE 6

  procedure ZONE_SERREE is										--| LE BLOC DU DIALOGUE (OU DE SON MODELE) EST
    T			: DLOGS.HDL;								--| DEPLACE PENDANT L'OPERATION, PAR LA PROCEDURE
    A0			: ADDRESS;								--| DE GAIN DE PLACE OU PAR LE TASSEMENT DE LA ZONE
    procedure SERRE is
    begin
      A0 := EN_POIGNEE( D ).all;
      ARME( EN_POIGNEE( D ) );
    end SERRE;
    procedure LACHE ( OU :STRING ) is
    begin
      DESARME;
      if D /= null and then EN_POIGNEE( D ).all /= A0 then DEPLACES := DEPLACES + 1; end if;
      CONTROLE( OU & ", EN ZONE SERREE" );
    end LACHE;
  begin
    SCENE( 7, "LA ZONE SERREE" );
    PARAMS( "^0", "^1", "^2", "^3" );									--| DES PARAMETRES SANS EFFET : PARAM_TEXT EST ESSAYE A LA SCENE 2
    T := MODELE_DE( GRAND );
    ARME( EN_POIGNEE( T ) );
    D := NEW_DIALOG( T );
    DESARME;
    DLOGS.DISPOS_HANDLE( T );
    MODELE_SELON( GRAND );
    if D = null then ECHEC( "NEW_DIALOG REND UN DIALOGUE NUL" ); return; end if;
    RETOUR_AU_PORT;
    POSE_TRACEUR( 7 );
    CONTROLE( "NEW_DIALOG, LE MODELE DEPLACE" );
    SERRE; TEXTE_ITEM( 3, "Un texte plus long que celui du modele, pour que sa poignee grandisse" ); LACHE( "SET_I_TEXT" );
    SERRE; DRAW_DIALOG( D ); LACHE( "DRAW_DIALOG" );
    SERRE; SELECTIONNE( 5, 0, 3 ); LACHE( "SEL_I_TEXT" );
    SERRE;
    for K in 1 .. 24 loop FRAPPE( CHARACTER'VAL( 96 + K ), "FRAPPE" ); end loop;
    LACHE( "24 TOUCHES" );
    SERRE; FRAPPE( ASCII.HT, "TAB" ); LACHE( "TAB" );
    SERRE; CACHE_ITEM( 4 ); LACHE( "HIDE_D_ITEM" );
    SERRE; MONTRE_ITEM( 4 ); LACHE( "SHOW_D_ITEM" );
    SERRE; if not CLIQUE( 5, "CLIC" ) then null; end if; LACHE( "UN CLIC DANS UN CHAMP" );
    SERRE; RAFRAICHIT; SERVIR; LACHE( "MISE A JOUR" );
    SERRE;
    DETRUIT;
    DESARME;
    VERIFIE( ARMEMENTS >= 9 and DEPLACES >= 3, "LA ZONE N'A ETE SERREE QUE" & NATURAL'IMAGE( ARMEMENTS ) & " FOIS, LE BLOC DEPLACE"
      & NATURAL'IMAGE( DEPLACES ) & " FOIS" );
  end ZONE_SERREE;

--______________________________________________________________________________________________________________________
--  SCENE 7

  procedure HASARDS is
    SERRER		: constant BOOLEAN		:= GRAINE mod 2 = 0;
    TEXTES		: constant array ( 0 .. 3 ) of POSITIVE := ( 3, 4, 5, 9 );
    ALPHABET		: constant STRING		:= "abcdefghij klmnop qrstuvwxyz ABCDEF ^0^1^2^3^^7.,";
    SANS_PARAM		: constant STRING		:= "abcdefghij klmnop qrstuvwxyz ABCDEF .,;:!?-+*=/()";
    DESC_OP		: STRING( 1 .. 40 );
    L_DESC		: NATURAL;

    function TEXTE ( MAXIMUM :NATURAL ) return STRING is
      S			  : STRING( 1 .. HASARD( MAXIMUM + 1 ) );
    begin
      for I in S'RANGE loop
        if FIGE then S( I ) := SANS_PARAM( 1 + HASARD( SANS_PARAM'LENGTH ) ); else S( I ) := ALPHABET( 1 + HASARD( ALPHABET'LENGTH ) ); end if;
      end loop;
      return S;
    end TEXTE;

    procedure NOTE ( S :STRING ) is
    begin
      L_DESC := S'LENGTH; DESC_OP( 1 .. L_DESC ) := S;
    end NOTE;

    function OPERATION ( N :POSITIVE ) return BOOLEAN is							--| FAUX AU PREMIER ECART
      I			  : NATURAL;
      B			  : RECT;
      BON			  : BOOLEAN		  := TRUE;
      FRAIS		  : BOOLEAN		  := TRUE;					--| LES MISES A JOUR SONT SERVIES AVANT LE CONTROLE
    begin
      if SERRER then ARME( EN_POIGNEE( D ) ); end if;
      case HASARD( 12 ) is
        when 0 | 1 =>
          I := TEXTES( HASARD( 4 ) );
          if EST_TEXTE( M( I ).GENRE ) then
            NOTE( "SET_I_TEXT( " & IMG( I ) & " )" );
            TEXTE_ITEM( I, TEXTE( 45 ) );
            FRAIS := M( I ).CACHE;
          else
            NOTE( "RIEN" );
          end if;
        when 2 =>
          I := 1 + HASARD( NB );
          NOTE( "HIDE_D_ITEM( " & IMG( I ) & " )" );
          CACHE_ITEM( I );
        when 3 =>
          I := 1 + HASARD( NB );
          NOTE( "SHOW_D_ITEM( " & IMG( I ) & " )" );
          MONTRE_ITEM( I );
        when 4 =>
          I := 1 + HASARD( NB + 1 );
          NOTE( "SEL_I_TEXT( " & IMG( I ) & " )" );
          SELECTIONNE( I, HASARD( 30 ), HASARD( 30 ) );
        when 5 =>
          if FIGE then
            NOTE( "RIEN" );
          else
            NOTE( "PARAM_TEXT" );
            PARAMS( TEXTE( 12 ), TEXTE( 30 ), TEXTE( 5 ), TEXTE( 12 ) );
            RAFRAICHIT;
          end if;
        when 6 | 7 =>
          I := HASARD( 10 );
          if COURANT /= 0 and then M( POSITIVE( COURANT ) ).LEN > 40 then I := 0; end if;
          if I = 0 then
            NOTE( "RETOUR ARRIERE" ); BON := FRAPPE( ASCII.BS, "RETOUR ARRIERE" );
          elsif I = 1 then
            NOTE( "TAB" ); BON := FRAPPE( ASCII.HT, "TAB" );
          elsif I = 2 then
            NOTE( "COMMANDE-K" ); BON := FRAPPE( 'k', "COMMANDE-K", CMD => TRUE );
          elsif I = 3 then
            NOTE( "TOUCHE REPETEE" ); BON := FRAPPE( 'r', "TOUCHE REPETEE", QUOI => AUTO_KEY );
          else
            NOTE( "TOUCHE" ); BON := FRAPPE( ALPHABET( 1 + HASARD( 26 ) ), "TOUCHE" );
          end if;
        when 8 =>
          I := 1 + HASARD( NB );
          if not M( I ).CACHE then
            NOTE( "CLIC SUR L'ITEM " & IMG( I ) );
            BON := CLIQUE( I, "CLIC SUR L'ITEM " & IMG( I ) );
          else
            NOTE( "RIEN" );
          end if;
        when 9 =>
          NOTE( "DRAW_DIALOG" );
          if HASARD( 2 ) = 0 then
            SET_PORT( PORT_OF( D.all.all.E.WIN ) );
            DRAW_DIALOG( D );
            VERIFIE( GET_PORT = PORT_OF( D.all.all.E.WIN ), "DRAW_DIALOG CHANGE LE PORT COURANT" );
            SET_PORT( PORT_AVANT );
          else
            DRAW_DIALOG( D );
          end if;
        when 10 =>
          I := 3 + 6 * HASARD( 2 );
          if M( I ).GENRE = STATIC_TEXT and not M( I ).CACHE then
            NOTE( "SET_D_ITEM( " & IMG( I ) & " )" );
            B := M( I ).BOITE;
            B.TOP_LEFT.H := 60 + SHORT( HASARD( 20 ) ); B.BOT_RIGHT.H := 370 + SHORT( HASARD( 20 ) );
            SET_D_ITEM( D, ITEM_ID( I ), STATIC_TEXT, M( I ).ACTIF, POIGNEE( I ), B );
            M( I ).BOITE := B;
            RAFRAICHIT;
          else
            NOTE( "RIEN" );
          end if;
        when others =>
          if HASARD( 5 ) = 0 then
            NOTE( "DISPOSE_DIALOG PUIS NEW_DIALOG" );
            DESARME;
            DETRUIT;
            CREE( GRAND ); RETOUR_AU_PORT;
            if D = null then ECHEC( "NEW_DIALOG REND UN DIALOGUE NUL" ); return FALSE; end if;
            POSE_TRACEUR( 7 );
          else
            NOTE( "RIEN" );
          end if;
      end case;
      DESARME;
      if not BON then
        DIT( "  A L'OPERATION" & POSITIVE'IMAGE( N ) );
        return FALSE;
      end if;
      if not CONTROLE( "OPERATION" & POSITIVE'IMAGE( N ) & " (" & DESC_OP( 1 .. L_DESC ) & ")", SERVI => FRAIS ) then return FALSE; end if;
      return TRUE;
    exception
      when others =>
        DESARME;
        ECHEC( "OPERATION" & POSITIVE'IMAGE( N ) & " (" & DESC_OP( 1 .. L_DESC ) & ") : EXCEPTION" );
        return FALSE;
    end OPERATION;

  begin
    SCENE( 8, "AU HASARD" );
    PARAMS( "^0", "^1", "^2", "^3" );									--| DES PARAMETRES SANS EFFET : PARAM_TEXT EST ESSAYE A LA SCENE 2
    NOTE( "DEBUT" );
    CREE( GRAND ); RETOUR_AU_PORT;
    if D = null then ECHEC( "NEW_DIALOG REND UN DIALOGUE NUL" ); return; end if;
    POSE_TRACEUR( 7 );
    CONTROLE( "LE DIALOGUE NEUF" );
    for N in 1 .. NB_OPS loop
      exit when not OPERATION( N );
    end loop;
    DESARME;
    if D /= null then DETRUIT; end if;
  end HASARDS;

--______________________________________________________________________________________________________________________

  procedure PREPARE_RESSOURCES is									--| L'ALERTE 1000 DU BANC, DANS UN FICHIER DE
    use FILES, RESOURCES;										--| RESSOURCES CREE SUR LE VOLUME
    VOL			: VOLUME;
    RACINE		: FOLDER;
    T			: DLOGS.HDL;
  begin
    VOL := MOUNT( FLOPPY_DRVR.FLOPPY_A );
    RACINE := ROOT_FOLDER( VOL );
    CREATE_RES_FILE( "BANC_DIALOGUES", RACINE );
    OPEN_RES_FILE( FICHIER_RES, "BANC_DIALOGUES", RACINE );
    T := MODELE_DE( PETIT, VISIBLE => FALSE, TITRE => -1,
      ETAPES => ( 0 => ( BOLD_ITM => FALSE, BOX_DRWN => TRUE, SOUND => 2 ), 1 => ( BOLD_ITM => TRUE, BOX_DRWN => TRUE, SOUND => 1 ),
      2 => ( BOLD_ITM => TRUE, BOX_DRWN => FALSE, SOUND => 3 ), 3 => ( BOLD_ITM => FALSE, BOX_DRWN => TRUE, SOUND => 0 ) ) );
    ADD_RESOURCE( EN_POIGNEE( T ), ( 'D', 'L', 'O', 'G' ), 1000, "" );
    AVEC_RESSOURCES := GET_RESOURCE( ( 'D', 'L', 'O', 'G' ), 1000 ) /= null;
  exception
    when others => AVEC_RESSOURCES := FALSE;
  end PREPARE_RESSOURCES;

  function  JOUE ( N :POSITIVE ) return BOOLEAN is							--| SEULE : 0 TOUTES LES SCENES, N LA SCENE N,
  begin												--| -N TOUTES SAUF LA SCENE N
    return SEULE = 0 or SEULE = N or ( SEULE < 0 and SEULE /= -N );
  end JOUE;

  procedure BUREAU is
  begin
    MOI := CUR_TSK;											--| LE BANC EST LE BUREAU
    GLOBALES.FINDER_TSK := MOI;
    GLOBALES.INTERACTIVE_TSK := MOI;
    GLOBALES.INTERACTABLES := NO_TSK;
    SET_GADR( MOI, MES_GLOBALES'ADDRESS );

    declare
      NB_DRIVERS		  : constant SHORT		  := RESOURCES.COUNT_RESOURCES( ( 'D', 'R', 'V', 'R' ) );
      DRVR		  : DEVICES.DRIVER;
      RES_H		  : MEMORY.HDL;
      ID			  : SHORT;
      RTYP		  : TYPES.RES_TYPE;
      NAME		  : STRING( 1 .. 32 );
    begin
      for I in 1 .. NB_DRIVERS loop
        RES_H := RESOURCES.GET_IND_RESOURCE( ( 'D', 'R', 'V', 'R' ), I );
        RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );
        DEVICES.OPEN_DRIVER( DRVR, ID );
      end loop;
    end;
    SET_EVENT_MASK( EVERY_EVENT );
    PORT_AVANT := GET_W_MGR_PORT;
    SET_PORT( PORT_AVANT );
    PORT_ATTENDU := PORT_AVANT;

    declare											--| LE VOLUME INSERE : SON DISK_EVENT
      E			  : EVENT_RECORD;
    begin
      for I in 1 .. 200 loop
        GET_OS_EVENT( NONE + DISK_EVENT, E );
        exit when E.WHAT = DISK_EVENT;
        delay 0.05;
      end loop;
    end;

    declare
      F			  : TEXT_IO.FILE_TYPE;
      package ENTIERS  is new TEXT_IO.INTEGER_IO( INTEGER );
    begin
      TEXT_IO.OPEN( F, TEXT_IO.IN_FILE, "ESSAI_DIALOGUES.PARAM" );
      ENTIERS.GET( F, GRAINE ); ENTIERS.GET( F, NB_OPS ); ENTIERS.GET( F, SEULE );
      ENTIERS.GET( F, MODE );
      TEXT_IO.CLOSE( F );
    exception
      when others => null;
    end;
    GERME := LONG( GRAINE );
    FIGE := MODE = 1;
    ADR_TRACE := TRACEUR'ADDRESS;

    SET_GROW_ZONE( GAGNE_DE_LA_PLACE'ADDRESS );
    CALIBRE;
    OPEN_PORT( PORT_MODELE );
    SET_PORT( PORT_AVANT );
    PREPARE_RESSOURCES;
    SET_PORT( PORT_AVANT );

    if JOUE( 1 ) then begin CREATION; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    D := null; RETOUR_AU_PORT;
    if JOUE( 2 ) then begin TRACE; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    D := null; RETOUR_AU_PORT;
    if JOUE( 3 ) then begin LES_ITEMS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    D := null; RETOUR_AU_PORT;
    if JOUE( 4 ) then begin EVENEMENTS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    D := null; RETOUR_AU_PORT;
    if JOUE( 5 ) then begin MODAL_ET_SOURIS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    D := null; RETOUR_AU_PORT;
    if JOUE( 6 ) then begin ALERTES; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    D := null; RETOUR_AU_PORT;
    if JOUE( 7 ) then begin ZONE_SERREE; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    DESARME; D := null; RETOUR_AU_PORT;
    if JOUE( 8 ) then begin HASARDS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( LONG( ECHECS_SCENE ) ) & " ECHEC(S)" ); end if;

    DIT( "BILAN" & NATURAL'IMAGE( ECHECS ) & " ECHEC(S)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;

  exception
    when others =>
      DIT( "  ECHEC EXCEPTION NON RATTRAPEE (VOIR LE MESSAGE QUI SUIT)" );
      ASM_CODE.SLIT;
      ASM_CODE.HALTED := TRUE;
      raise;
  end BUREAU;

  procedure GO is											--| COMME FINDER_CODE.GO
    STK_SIZE		: constant SBYTES		:= 128 * 1024;
    HEAP_SIZE		: constant SBYTES		:= 1024 * 1024 - STK_SIZE;
    function TO_ADDRESS  is new UNCHECKED_CONVERSION( ZONE, ADDRESS );
  begin
    MES_GLOBALES.MEM_SIZE := 1024 * 1024;
    MES_GLOBALES.STK_SIZE := STK_SIZE;
    NEW_ZONE( HEAP_SIZE, STK_SIZE );
    NOYAU.GO( "Finder", HEAP_SIZE, STK_SIZE, OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( MES_GLOBALES.MEM_SIZE ) ),
      BUREAU'ADDRESS );
  end GO;

end  BANC_DIALOGUES;
