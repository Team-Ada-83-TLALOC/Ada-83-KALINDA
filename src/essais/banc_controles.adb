--        BANC_CONTROLES                BANC DE CONTROLS (LOT 6O), SANS BUREAU (PROGRAMME PRINCIPAL : ESSAI_CONTROLES)
--
--        LANCE PAR scripts/essai_controles.sh, UNE GRAINE PAR EXECUTION. L'ENTREE STANDARD DONNE "I FA" ; LE FICHIER
--        ESSAI_CONTROLES.PARAM DU REPERTOIRE COURANT DONNE LA GRAINE, LE NOMBRE D'OPERATIONS DE LA SCENE AU HASARD ET LA
--        SCENE A JOUER SEULE (0 : TOUTES).
--
--        LE BANC TIENT LA PLACE DU BUREAU (COMME BANC_FENETRES). IL OUVRE DEUX FENETRES DE 312 x 210, DECOUPEES EN NEUF
--        CASES DE 104 x 70 ; CHAQUE CASE PORTE AU PLUS UN CONTROLE, QUI N'EN SORT PAS : LES CONTROLES NE SE RECOUVRENT DONC
--        JAMAIS. IL TIENT UN MODELE DE CHAQUE CONTROLE (VARIANTE, CADRE, VISIBLE, ALLUMAGE, VALEUR ET BORNES, TITRE,
--        REFERENCE, ACTION, RANG DE CREATION) ET, APRES CHAQUE OPERATION, COMPARE LE SYSTEME AU MODELE (CONTROLE) :
--          - LE PORT COURANT, ET DANS LE PORT DE CHAQUE FENETRE LE STYLO, LA POLICE, LE STYLE, LA TAILLE ET LE MODE DU
--            TEXTE, LE MOTIF DU FOND ET LA DECOUPE : RIEN N'A CHANGE ;
--          - LA LISTE DE CHAQUE FENETRE (CONTROL_LIST_OF, NEXT_OF) : LES CONTROLES DU MODELE, DU DERNIER CREE AU PREMIER ;
--          - LES CHAMPS LUS PAR L'INTERFACE (VALEUR, BORNES, TITRE, CADRE, FENETRE, REFERENCE, ACTION) ;
--          - L'ECRAN, PAR QUATRE IMAGES DU CONTENU DE CHAQUE FENETRE (COPY_BITS VERS UN PLAN EN MEMOIRE) : JUSTE APRES
--            L'OPERATION ; APRES AVOIR SERVI LES MISES A JOUR ; APRES UN TRACE COMPLET (ERASE_RECT, DRAW_CONTROLS) ; APRES
--            UN TRACE COMPLET FAIT AVEC UN STYLO ET UNE POLICE ORDINAIRES. LES QUATRE DOIVENT ETRE EGALES : UNE OPERATION
--            LAISSE L'ECRAN COMME UN TRACE COMPLET LE FERAIT, ET LE TRACE NE DEPEND PAS DU STYLO NI DE LA POLICE DU PORT ;
--          - LA DERNIERE IMAGE, CASE PAR CASE, CONTRE LE MODELE (SONDE) : UNE CASE SANS CONTROLE VISIBLE EST BLANCHE, RIEN
--            NE DEPASSE DU CADRE D'UN CONTROLE, LE CADRE D'UN BOUTON, SON INVERSION, SON TITRE CENTRE, LA CASE ET SA COCHE,
--            LE ROND ET SON POINT, LE TITRE A 16 PIXELS, LES FLECHES ALLUMEES OU NON, LE CURSEUR A LA PLACE QUE DONNE LA
--            VALEUR, LA GLISSIERE BLANCHE D'UNE BARRE INACTIVE ;
--          - LA MISE A JOUR QUE DOIT DEMANDER UNE OPERATION QUI EFFACE (HIDE_CONTROL, DISPOSE_CONTROL, MOVE_CONTROL ...) ;
--          - TEST_CONTROL AU CENTRE DE CHAQUE CONTROLE ET FIND_CONTROL EN DES POINTS AU HASARD.
--
--        LES REGLES ATTENDUES SONT CELLES DU LOT 6O (INSIDE MACINTOSH I-309, "THE CONTROL MANAGER", ET LES DECISIONS DE
--        VINCENT) : DISPOSE_CONTROL REND TOUT ET REMET SON ARGUMENT A NUL ; UN CONTROLE INACTIF REND INACTIVE A
--        TEST_CONTROL ET A FIND_CONTROL, ET NOTHING A TRACK_CONTROL ; GET_NEW_CONTROL N'EST PAS FAIT (NUL) ; LE TITRE
--        D'UNE CASE OU D'UN ROND PART A 16 PIXELS DU BORD, LA CROIX RESTE DANS LE CADRE, LA COCHE D'UNE CASE INACTIVE EST
--        GARDEE ET GRISEE.
--
--        LA SCENE 6 SERRE LA ZONE : AVANT CHAQUE OPERATION, ELLE NE LAISSE DE LIBRE QUE DEUX BLOCS D'UN EN-TETE, L'UN SOUS
--        LA FICHE DU CONTROLE, L'AUTRE AU-DESSUS ; LA PREMIERE ALLOCATION DE L'OPERATION COMPACTE DONC LA ZONE ET DEPLACE
--        LA FICHE (LE RESTE DE LA PLACE EST RENDU PAR LA PROCEDURE DE GAIN DE PLACE DU BANC). UNE ROUTINE QUI GARDE UN
--        RENOMMAGE DE LA FICHE A TRAVERS UNE ALLOCATION ECRIT ALORS A L'ANCIENNE PLACE.
--
--        SORTIE : "SCENE N TITRE", DES LIGNES "  ECHEC ..." (LES DIX PREMIERES PAR SCENE), "  N ECHEC(S)" PAR SCENE EN
--        ECHEC, LES LIGNES "ACTION N" POUR LE SCRIPT, PUIS "BILAN N ECHEC(S)".

with TEXT_IO, SYSTEM, UNCHECKED_CONVERSION, CALENDAR;
with ASM_CODE, TYPES, MEMORY, KALINDA, GLOBALES;
use  TYPES, KALINDA;

          package body	BANC_CONTROLES	is

  use MEMORY, NOYAU, EVENTS, DRAW, WINDOWS, CONTROLS;

  MOI			  : TSK;
  MES_GLOBALES		  : GLOBALES.PROG_TASK_GLOBS;
  ECHECS, ECHECS_SCENE	  : NATURAL		  := 0;
  GRAINE, NB_OPS		  : INTEGER		  := 1;
  SEULE			  : INTEGER		  := 0;						--| UNE SCENE SEULEMENT (0 : TOUTES)
  GERME			  : LONG			  := 1;

  function  EN_FENETRE	  is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOWS.WINDOW );
  function  EN_POIGNEE	  is new UNCHECKED_CONVERSION( CONTROLS.CONTROL, MEMORY.HDL );
  function  EN_CONTROLE	  is new UNCHECKED_CONVERSION( MEMORY.HDL, CONTROLS.CONTROL );

  LARG			  : constant		  := 312;						--| LE CONTENU D'UNE FENETRE
  HAUT			  : constant		  := 210;
  LCASE			  : constant		  := 104;						--| UNE CASE
  HCASE			  : constant		  := 70;
  NBF			  : constant		  := 2;						--| FENETRES
  NBC			  : constant		  := 9;						--| CASES PAR FENETRE
  CADRE			  : constant RECT		  := ( ( H => 0, V => 0 ), ( H => LARG, V => HAUT ) );
  subtype IMAGE		  is BITS_PLANE( 0 .. HAUT - 1, 0 .. LARG - 1 );
  subtype NUM_F		  is INTEGER range 1 .. NBF;
  subtype NUM_C		  is INTEGER range 1 .. NBC;

  NB_TITRES		  : constant		  := 6;
  subtype NUM_TITRE		  is INTEGER range 1 .. NB_TITRES;
  LARGEURS		  : array ( NUM_TITRE ) of SHORT;						--| EN POLICE DU SYSTEME

  type FICHE		  is record
                                  LA			  : BOOLEAN;					--| LA CASE PORTE UN CONTROLE
                                  C			  : CONTROL;
                                  GENRE			  : VARIANT;
                                  B			  : RECT;
                                  VU			  : BOOLEAN;
                                  ALLUME		  : CONTROL_PART;
                                  VAL, MINI, MAXI		  : SHORT;
                                  TITRE			  : NUM_TITRE;
                                  REF			  : MEMORY.HDL;
                                  ACT			  : SYSTEM.ADDRESS;
                                  AGE			  : NATURAL;					--| RANG DE CREATION
                                end record;
  type CASES		  is array ( NUM_C ) of FICHE;
  type ETAT_PORT		  is record
                                  STYLO			  : PEN_STATE;
                                  POLICE, TAILLE		  : SHORT;
                                  STYLE_TEXTE		  : STYLE;
                                  MODE_TEXTE		  : TRANSFER_MODE;
                                  FOND			  : PATTERN;
                                end record;
  type FENETRE		  is record
                                  W			  : WINDOW;
                                  K			  : CASES;
                                  AVANT			  : ETAT_PORT;
                                  DECOUPE		  : RGN_HDL;					--| LA DECOUPE AVANT L'OPERATION
                                  MAJ			  : NATURAL;					--| MISES A JOUR SERVIES
                                  ATTEND_MAJ		  : BOOLEAN;
                                end record;
  F			  : array ( NUM_F ) of FENETRE;
  AGES			  : NATURAL		  := 0;
  PORT_AVANT		  : GRAF_PORT;
  BIZARRE			  : BOOLEAN		  := FALSE;					--| LE STYLO ET LA POLICE DES PORTS
  TOUCHEE			  : NATURAL		  := 0;						--| LA FENETRE DE L'OPERATION (0 : TOUTES)
  NB_CONTROLES		  : NATURAL		  := 0;

  IM_OP, IM_MAJ, IM_TOUT, IM_NET : IMAGE;

  APPELS_ACTION		  : NATURAL		  := 0;						--| L'ACTION DE TRACK_CONTROL
  DERNIER_C		  : CONTROL;
  DERNIERE_P		  : CONTROL_PART;
  ACTION_CHANGE_PORT	  : BOOLEAN		  := FALSE;
  ACTION_AVANCE		  : BOOLEAN		  := FALSE;
  ALLUME_PENDANT		  : BOOLEAN		  := FALSE;
  SONDE_PENDANT		  : POINT;

  RESERVES		  : array ( 1 .. 300 ) of MEMORY.HDL;						--| BLOCS D'UN EN-TETE, SOUS LES FICHES
  NB_RESERVES		  : NATURAL		  := 0;
  DEPLACEMENTS, ARMEMENTS	  : NATURAL		  := 0;
  RESTE_ARME		  : LONG			  := 0;						--| BITS A LAISSER POUR UN SEUL EN-TETE LIBRE
  COUSSIN			  : MEMORY.HDL		  := null;					--| LE RESTE DE LA ZONE, RENDU PAR LA PROCEDURE
												--| DE GAIN DE PLACE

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
    if ECHECS_SCENE <= 10 then
      DIT( "  ECHEC " & S );
    end if;
  end ECHEC;

  procedure ECHEC_DIT ( S :STRING ) is									--| UN ECHEC TOUJOURS ECRIT (LA MEMOIRE PERDUE)
  begin
    ECHECS := ECHECS + 1;
    ECHECS_SCENE := ECHECS_SCENE + 1;
    DIT( "  ECHEC " & S );
  end ECHEC_DIT;

  procedure VERIFIE ( B :BOOLEAN; S :STRING ) is
  begin
    if not B then ECHEC( S ); end if;
  end VERIFIE;

  function  IMG ( N :LONG ) return STRING is
    S			  : constant STRING		  := LONG'IMAGE( N );
  begin
    if N >= 0 then return S( S'FIRST + 1 .. S'LAST ); end if;
    return S;
  end IMG;

  function  IMG ( N :SHORT ) return STRING is
  begin
    return IMG( LONG( N ) );
  end IMG;

  function  IMG ( N :INTEGER ) return STRING is
  begin
    return IMG( LONG( N ) );
  end IMG;

  function  IMG ( P :POINT ) return STRING is
  begin
    return "(" & IMG( P.H ) & "," & IMG( P.V ) & ")";
  end IMG;

  function  IMG ( R :RECT ) return STRING is
  begin
    return "(" & IMG( R.TOP_LEFT.H ) & "," & IMG( R.TOP_LEFT.V ) & "," & IMG( R.BOT_RIGHT.H ) & "," & IMG( R.BOT_RIGHT.V ) & ")";
  end IMG;

  function  HASARD ( N :POSITIVE ) return NATURAL is							--| 0 .. N - 1 (LEHMER, METHODE DE SCHRAGE)
  begin
    GERME := 16807 * ( GERME mod 127773 ) - 2836 * ( GERME / 127773 );
    if GERME <= 0 then GERME := GERME + 2147483647; end if;
    return NATURAL( GERME mod LONG( N ) );
  end HASARD;

  function  ENTRE ( A, B :INTEGER ) return SHORT is							--| A .. B
  begin
    return SHORT( A + HASARD( B - A + 1 ) );
  end ENTRE;

  procedure SCENE ( N :POSITIVE; TITRE :STRING ) is
  begin
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( LONG( ECHECS_SCENE ) ) & " ECHEC(S)" ); end if;
    ECHECS_SCENE := 0;
    DIT( "SCENE" & POSITIVE'IMAGE( N ) & " " & TITRE );
  end SCENE;

  function  PT ( H, V :INTEGER ) return POINT is
  begin
    return ( V => SHORT( V ), H => SHORT( H ) );
  end PT;

  function  RC ( G, H, D, B :INTEGER ) return RECT is							--| GAUCHE, HAUT, DROITE, BAS
  begin
    return ( ( H => SHORT( G ), V => SHORT( H ) ), ( H => SHORT( D ), V => SHORT( B ) ) );
  end RC;

  function  DANS ( P :POINT; R :RECT ) return BOOLEAN is							--| BORDS DROIT ET BAS EXCLUS
  begin
    return P.H >= R.TOP_LEFT.H and P.H < R.BOT_RIGHT.H and P.V >= R.TOP_LEFT.V and P.V < R.BOT_RIGHT.V;
  end DANS;

  function  NOM ( NF :NUM_F; NC :NUM_C ) return STRING is
  begin
    return "F" & IMG( NF ) & ".C" & IMG( NC );
  end NOM;

  function  TITRE ( N :NUM_TITRE ) return STRING is
  begin
    case N is
      when 1 => return "";
      when 2 => return "OK";
      when 3 => return "Bouton";
      when 4 => return "Enregistrer";
      when 5 => return "Hop";
      when 6 => return "Bien trop long pour tenir";
    end case;
  end TITRE;

  function  CASE_DE ( NC :NUM_C ) return RECT is
    G			  : constant INTEGER	  := ( ( NC - 1 ) mod 3 ) * LCASE;
    H			  : constant INTEGER	  := ( ( NC - 1 ) / 3 ) * HCASE;
  begin
    return RC( G, H, G + LCASE, H + HCASE );
  end CASE_DE;

--______________________________________________________________________________________________________________________
--        LE MODELE

  function  VERTICALE ( X :FICHE ) return BOOLEAN is
  begin
    return X.B.BOT_RIGHT.V - X.B.TOP_LEFT.V > X.B.BOT_RIGHT.H - X.B.TOP_LEFT.H;
  end VERTICALE;

  function  COURSE ( X :FICHE ) return SHORT is
    D			  : SHORT;
  begin
    if VERTICALE( X ) then D := X.B.BOT_RIGHT.V - X.B.TOP_LEFT.V;
    else D := X.B.BOT_RIGHT.H - X.B.TOP_LEFT.H;
    end if;
    D := D - 3 * SCROLLER_WIDTH + 2;
    if D < 0 then D := 0; end if;
    return D;
  end COURSE;

  function  POSITION ( X :FICHE ) return SHORT is
    A			  : constant LONG		  := LONG( X.MAXI ) - LONG( X.MINI );
  begin
    if A <= 0 then return 0; end if;
    return SHORT( ( LONG( X.VAL ) - LONG( X.MINI ) ) * LONG( COURSE( X ) ) / A );
  end POSITION;

  function  CURSEUR ( X :FICHE ) return RECT is								--| LE CARRE DU CURSEUR
    P			  : SHORT;
  begin
    if VERTICALE( X ) then
      P := X.B.TOP_LEFT.V + SCROLLER_WIDTH - 1 + POSITION( X );
      return ( ( H => X.B.TOP_LEFT.H, V => P ), ( H => X.B.BOT_RIGHT.H, V => P + SCROLLER_WIDTH ) );
    end if;
    P := X.B.TOP_LEFT.H + SCROLLER_WIDTH - 1 + POSITION( X );
    return ( ( H => P, V => X.B.TOP_LEFT.V ), ( H => P + SCROLLER_WIDTH, V => X.B.BOT_RIGHT.V ) );
  end CURSEUR;

  function  PARTIE ( X :FICHE; P :POINT ) return CONTROL_PART is						--| LA PARTIE EN P, VISIBLE OU NON
    T			  : RECT;
  begin
    if not DANS( P, X.B ) then return NOTHING; end if;
    if X.ALLUME = INACTIVE then return INACTIVE; end if;
    if X.GENRE /= SCROLL_BAR then return BUTTON_OR_BOX; end if;
    T := CURSEUR( X );
    if VERTICALE( X ) then
      if	  P.V < X.B.TOP_LEFT.V + SCROLLER_WIDTH	 then return UP_ARROW;
      elsif P.V < T.TOP_LEFT.V		 then return PAGE_UP;
      elsif P.V < T.BOT_RIGHT.V		 then return THUMB;
      elsif P.V < X.B.BOT_RIGHT.V - SCROLLER_WIDTH then return PAGE_DOWN;
      else				      return DOWN_ARROW;
      end if;
    end if;
    if	P.H < X.B.TOP_LEFT.H + SCROLLER_WIDTH  then return UP_ARROW;
    elsif P.H < T.TOP_LEFT.H		         then return PAGE_UP;
    elsif P.H < T.BOT_RIGHT.H		         then return THUMB;
    elsif P.H < X.B.BOT_RIGHT.H - SCROLLER_WIDTH then return PAGE_DOWN;
    else					    return DOWN_ARROW;
    end if;
  end PARTIE;

  function  SUIVANT ( NF :NUM_F; AGE :NATURAL ) return NATURAL is						--| LA CASE DU CONTROLE LE PLUS RECENT PARMI
    M			  : NATURAL		  := 0;						--| CEUX CREES AVANT AGE (0 : AUCUN)
    R			  : NATURAL		  := 0;
  begin
    for NC in NUM_C loop
      if F( NF ).K( NC ).LA and then F( NF ).K( NC ).AGE < AGE and then F( NF ).K( NC ).AGE >= M then
        M := F( NF ).K( NC ).AGE; R := NC;
      end if;
    end loop;
    return R;
  end SUIVANT;

  procedure TOUCHE ( NF :NUM_F; P :POINT; NC :out NATURAL; Z :out CONTROL_PART ) is				--| CE QUE FIND_CONTROL DOIT RENDRE
    K			  : NATURAL		  := SUIVANT( NF, NATURAL'LAST );
  begin
    while K /= 0 loop
      if F( NF ).K( K ).VU and then PARTIE( F( NF ).K( K ), P ) /= NOTHING then
        NC := K; Z := PARTIE( F( NF ).K( K ), P );
        return;
      end if;
      K := SUIVANT( NF, F( NF ).K( K ).AGE );
    end loop;
    NC := 0; Z := NOTHING;
  end TOUCHE;

--______________________________________________________________________________________________________________________
--        LES PORTS, LES IMAGES, LES MISES A JOUR

  function  ETAT_DE ( P :GRAF_PORT ) return ETAT_PORT is
  begin
    return ( P.all.all.O.PN_STATE, P.all.all.O.TX_FONT, P.all.all.O.TX_SIZE, P.all.all.O.TX_FACE, P.all.all.O.TX_MODE,
             P.all.all.O.BK_PAT );
  end ETAT_DE;

  procedure REGLE ( NF :NUM_F; DROLE :BOOLEAN ) is							--| LE STYLO ET LA POLICE DU PORT D'UNE FENETRE
    SAUVE			  : constant GRAF_PORT	  := GET_PORT;
  begin
    SET_PORT( PORT_OF( F( NF ).W ) );
    if DROLE then
      PEN_SIZE( 3, 2 ); PEN_PAT( PAT_GRAY ); PEN_MODE( SRC_XOR ); MOVE_TO( PT( 7, 9 ) );
      TEXT_FONT( 3 ); TEXT_SIZE( 9 ); TEXT_MODE( SRC_XOR );
      TEXT_FACE( ( BOLD => TRUE, UNDERLINE => TRUE, others => FALSE ) );
    else
      PEN_NORMAL; MOVE_TO( PT( 0, 0 ) );
      TEXT_FONT( 0 ); TEXT_SIZE( 0 ); TEXT_MODE( SRC_OR );
      TEXT_FACE( ( others => FALSE ) );
    end if;
    SET_PORT( SAUVE );
  end REGLE;

  procedure PHOTO ( NF :NUM_F; I :in out IMAGE ) is							--| LE CONTENU DE LA FENETRE, LU A L'ECRAN
    SAUVE			  : constant GRAF_PORT	  := GET_PORT;
    P			  : constant GRAF_PORT	  := PORT_OF( F( NF ).W );
    DST			  : BIT_MAP		  := ( I'ADDRESS, LARG / 8, CADRE );
  begin
    SET_PORT( P );
    COPY_BITS( P.all.all.O.PORT_BITS, DST, CADRE, CADRE, SRC_COPY, null );
    SET_PORT( SAUVE );
  end PHOTO;

  procedure REDESSINE ( NF :NUM_F ) is									--| LE TRACE COMPLET
    SAUVE			  : constant GRAF_PORT	  := GET_PORT;
  begin
    SET_PORT( PORT_OF( F( NF ).W ) );
    ERASE_RECT( CADRE );
    DRAW_CONTROLS( F( NF ).W );
    SET_PORT( SAUVE );
  end REDESSINE;

  procedure SERT ( E :EVENT_RECORD ) is									--| UNE MISE A JOUR : LE TRACE COMPLET, DANS
    SAUVE			  : constant GRAF_PORT	  := GET_PORT;					--| LA REGION A METTRE A JOUR
    W			  : constant WINDOW		  := EN_FENETRE( E.MESSAGE );
  begin
    if E.WHAT = UPDATE_EVENT then
      BEGIN_UPDATE( W );
      for NF in NUM_F loop
        if W /= NO_WINDOW and then F( NF ).W = W then
          F( NF ).MAJ := F( NF ).MAJ + 1;
          REDESSINE( NF );
        end if;
      end loop;
      END_UPDATE( W );
      SET_PORT( SAUVE );
    end if;
  end SERT;

  procedure SERVIR is										--| JUSQU'A DEUX EVENEMENTS NULS DE SUITE
    X			  : EVENT_RECORD;
    N			  : NATURAL		  := 0;
  begin
    for I in 1 .. 200 loop
      GET_NEXT_EVENT( EVERY_EVENT, X );
      SERT( X );
      if X.WHAT = NULL_EVENT then N := N + 1; else N := 0; end if;
      exit when N = 2;
    end loop;
  end SERVIR;

  procedure SERVIR_VITE is										--| LES MISES A JOUR EN ATTENTE, SANS PASSER PAR
    X			  : EVENT_RECORD;								--| GET_NEXT_EVENT (QUI ATTEND QUAND IL N'Y A
  begin												--| RIEN)
    for I in 1 .. 50 loop
      CHECK_UPDATE( X );
      exit when X.WHAT /= UPDATE_EVENT;
      SERT( X );
    end loop;
  end SERVIR_VITE;

  procedure PREPARE ( COURANT :NATURAL; DROLE :BOOLEAN ) is							--| AVANT UNE OPERATION : LE PORT COURANT (0 :
    SAUVE			  : GRAF_PORT;								--| CELUI DES FENETRES), LE STYLO ET LA POLICE
  begin												--| DES DEUX PORTS, ET LEUR ETAT NOTE
    BIZARRE := DROLE; TOUCHEE := 0;
    for NF in NUM_F loop
      REGLE( NF, DROLE );
      F( NF ).AVANT := ETAT_DE( PORT_OF( F( NF ).W ) );
      SAUVE := GET_PORT;
      SET_PORT( PORT_OF( F( NF ).W ) );
      GET_CLIP( F( NF ).DECOUPE );
      SET_PORT( SAUVE );
      F( NF ).MAJ := 0; F( NF ).ATTEND_MAJ := FALSE;
    end loop;
    if COURANT = 0 then SET_PORT( GET_W_MGR_PORT ); else SET_PORT( PORT_OF( F( COURANT ).W ) ); end if;
    PORT_AVANT := GET_PORT;
  end PREPARE;

--______________________________________________________________________________________________________________________
--        L'IMAGE CONTRE LE MODELE

  function  NOIRS ( I :IMAGE; R :RECT ) return NATURAL is							--| PIXELS NOIRS DE R (BORNE A L'IMAGE)
    N			  : NATURAL		  := 0;
  begin
    for V in R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1 loop
      if V >= 0 and V < HAUT then
        for H in R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 loop
          if H >= 0 and H < LARG then
            if I( V, H ) then N := N + 1; end if;
          end if;
        end loop;
      end if;
    end loop;
    return N;
  end NOIRS;

  function  SURFACE ( R :RECT ) return NATURAL is
  begin
    if R.BOT_RIGHT.H <= R.TOP_LEFT.H or R.BOT_RIGHT.V <= R.TOP_LEFT.V then return 0; end if;
    return NATURAL( R.BOT_RIGHT.H - R.TOP_LEFT.H ) * NATURAL( R.BOT_RIGHT.V - R.TOP_LEFT.V );
  end SURFACE;

  function  BORD ( I :IMAGE; R :RECT ) return NATURAL is							--| PIXELS NOIRS DU POURTOUR DE R
  begin
    return NOIRS( I, R ) - NOIRS( I, ( R.TOP_LEFT + PT( 1, 1 ), R.BOT_RIGHT - PT( 1, 1 ) ) );
  end BORD;

  function  POURTOUR ( R :RECT ) return NATURAL is
  begin
    return SURFACE( R ) - SURFACE( ( R.TOP_LEFT + PT( 1, 1 ), R.BOT_RIGHT - PT( 1, 1 ) ) );
  end POURTOUR;

  procedure ETENDUE ( I :IMAGE; R :RECT; G, D :out SHORT ) is						--| LES COLONNES NOIRES EXTREMES DE R (G > D :
    A			  : SHORT			  := SHORT'LAST;					--| AUCUNE)
    B			  : SHORT			  := SHORT'FIRST;
  begin
    for V in R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1 loop
      for H in R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 loop
        if V >= 0 and V < HAUT and H >= 0 and H < LARG then
          if I( V, H ) then
            if H < A then A := H; end if;
            if H > B then B := H; end if;
          end if;
        end if;
      end loop;
    end loop;
    G := A; D := B;
  end ETENDUE;

  function  SONDE ( NF :NUM_F; NC :NUM_C; I :IMAGE; OU :STRING ) return BOOLEAN is				--| LA CASE NC DE L'IMAGE CONTRE LE MODELE
    X			  : FICHE			  renames F( NF ).K( NC );
    CS			  : constant RECT		  := CASE_DE( NC );
    B			  : constant RECT		  := X.B;
    TL			  : constant POINT		  := B.TOP_LEFT;
    BR			  : constant POINT		  := B.BOT_RIGHT;
    ACTIF			  : constant BOOLEAN	  := X.ALLUME /= INACTIVE;
    G, D			  : SHORT;
    function  KO ( S :STRING ) return BOOLEAN is
    begin
      ECHEC( OU & " : " & NOM( NF, NC ) & " " & VARIANT'IMAGE( X.GENRE ) & " " & IMG( B ) & " " & CONTROL_PART'IMAGE( X.ALLUME )
             & " : " & S );
      return FALSE;
    end KO;
    function  NOIR ( V, H :SHORT ) return BOOLEAN is
    begin
      return I( V, H );
    end NOIR;
  begin
    if not X.LA or else not X.VU then
      for AUTRE in NUM_C loop										--| UN CONTROLE D'UNE AUTRE CASE PEUT LA COUVRIR
        if AUTRE /= NC and then F( NF ).K( AUTRE ).LA and then F( NF ).K( AUTRE ).VU				--| (LA GRANDE BARRE DE LA SCENE 5)
           and then SURFACE( SECT_RECT( F( NF ).K( AUTRE ).B, CS ) ) /= 0 then
          return TRUE;
        end if;
      end loop;
      if NOIRS( I, CS ) /= 0 then
        ECHEC( OU & " : LA CASE " & NOM( NF, NC ) & " N'A PAS DE CONTROLE VISIBLE ET N'EST PAS BLANCHE" );
        return FALSE;
      end if;
      return TRUE;
    end if;
    if NOIRS( I, CS ) /= NOIRS( I, SECT_RECT( CS, B ) ) then return KO( "LE TRACE DEPASSE DU CADRE DU CONTROLE" ); end if;

    case X.GENRE is
      when PUSH_BUTTON =>
        if X.ALLUME = INACTIVE then
          if BORD( I, B ) * 5 < POURTOUR( B ) or BORD( I, B ) * 5 > POURTOUR( B ) * 4 then
            return KO( "BOUTON INACTIF : LE CADRE N'EST PAS GRISE" );
          end if;
        elsif X.ALLUME = BUTTON_OR_BOX then
          if not NOIR( TL.V + 1, TL.H + 1 ) then return KO( "BOUTON ALLUME : PAS INVERSE" ); end if;
        else
          if BORD( I, B ) /= POURTOUR( B ) then return KO( "BOUTON : LE CADRE N'EST PAS ENTIER" ); end if;
          if NOIRS( I, ( TL + PT( 1, 1 ), BR - PT( 1, 1 ) ) ) /= NOIRS( I, ( TL + PT( 3, 3 ), BR - PT( 3, 3 ) ) ) then
            return KO( "BOUTON : DE L'ENCRE ENTRE LE CADRE ET LE TITRE" );
          end if;
          ETENDUE( I, ( TL + PT( 3, 3 ), BR - PT( 3, 3 ) ), G, D );
          if TITRE( X.TITRE )'LENGTH = 0 then
            if G <= D then return KO( "BOUTON SANS TITRE : DE L'ENCRE DEDANS" ); end if;
          elsif G > D then
            return KO( "BOUTON : PAS DE TITRE" );
          elsif LARGEURS( X.TITRE ) <= BR.H - TL.H - 6 then							--| LE TITRE TIENT : IL EST CENTRE, EN POLICE
            declare											--| DU SYSTEME
              DEPART	  : constant SHORT		  := ( TL.H + BR.H ) / 2 - LARGEURS( X.TITRE ) / 2;
            begin
              if G < DEPART or G > DEPART + 3 or D >= DEPART + LARGEURS( X.TITRE ) or D < DEPART + LARGEURS( X.TITRE ) - 5 then
                return KO( "BOUTON : LE TITRE VA DES COLONNES " & IMG( G ) & " A " & IMG( D ) & ", ATTENDU DE " & IMG( DEPART )
                           & " A " & IMG( DEPART + LARGEURS( X.TITRE ) - 1 ) & " (CENTRE, EN POLICE DU SYSTEME)" );
              end if;
            end;
          end if;
        end if;

      when CHECK_BOX | RADIO_BUTTON =>
        declare
          BOITE		  : constant RECT		  := ( TL, TL + PT( 12, 12 ) );
          DEDANS		  : constant RECT		  := ( TL + PT( 2, 2 ), TL + PT( 10, 10 ) );
        begin
          if NOIRS( I, ( TL + PT( 12, 0 ), ( H => TL.H + 16, V => BR.V ) ) ) /= 0
             or NOIRS( I, ( TL + PT( 0, 12 ), ( H => TL.H + 16, V => BR.V ) ) ) /= 0 then
            return KO( "DE L'ENCRE AUTOUR DE LA CASE (ELLE EN DEPASSE, OU LE TITRE EST TROP PRES)" );
          end if;
          if not ACTIF then
            if NOIRS( I, BOITE ) = 0 then return KO( "INACTIF : LA CASE A DISPARU" ); end if;
            if X.GENRE = CHECK_BOX and BORD( I, BOITE ) = POURTOUR( BOITE ) then return KO( "INACTIF : LA CASE N'EST PAS GRISEE" ); end if;
            if ( X.VAL /= 0 ) /= ( NOIRS( I, DEDANS ) /= 0 ) then
              return KO( "INACTIF, VALEUR " & IMG( X.VAL ) & " : LA MARQUE N'EST PAS CELLE DE LA VALEUR" );
            end if;
          else
            if X.GENRE = CHECK_BOX then
              if BORD( I, BOITE ) /= POURTOUR( BOITE ) then return KO( "CASE : LE CADRE N'EST PAS ENTIER" ); end if;
              if ( X.VAL /= 0 ) /= ( NOIR( TL.V + 5, TL.H + 5 ) and NOIR( TL.V + 6, TL.H + 6 ) and NOIR( TL.V + 5, TL.H + 6 ) ) then
                return KO( "CASE, VALEUR " & IMG( X.VAL ) & " : LA CROIX N'EST PAS CELLE DE LA VALEUR" );
              end if;
              if ( X.ALLUME = BUTTON_OR_BOX ) /= NOIR( TL.V + 1, TL.H + 4 ) then return KO( "CASE : L'EPAISSISSEMENT" ); end if;
            else
              if not NOIR( TL.V, TL.H + 5 ) or not NOIR( TL.V + 5, TL.H ) then return KO( "ROND : LE CERCLE" ); end if;
              if ( X.VAL /= 0 ) /= ( NOIR( TL.V + 5, TL.H + 5 ) and NOIR( TL.V + 6, TL.H + 6 ) ) then
                return KO( "ROND, VALEUR " & IMG( X.VAL ) & " : LE POINT N'EST PAS CELUI DE LA VALEUR" );
              end if;
              if ( X.ALLUME = BUTTON_OR_BOX ) /= NOIR( TL.V + 1, TL.H + 5 ) then return KO( "ROND : L'EPAISSISSEMENT" ); end if;
            end if;
            ETENDUE( I, ( ( H => TL.H + 16, V => TL.V ), BR ), G, D );
            if TITRE( X.TITRE )'LENGTH = 0 then
              if G <= D then return KO( "SANS TITRE : DE L'ENCRE A DROITE DE LA CASE" ); end if;
            elsif BR.H - TL.H > 24 then
              if G > D then return KO( "PAS DE TITRE" ); end if;
              if G > TL.H + 19 then
                return KO( "LE TITRE COMMENCE A " & IMG( G - TL.H ) & " PIXELS DU BORD (ATTENDU : 16 A 19)" );
              end if;
            end if;
          end if;
        end;

      when SCROLL_BAR =>
        declare
          VERT		  : constant BOOLEAN	  := VERTICALE( X );
          T		  : constant RECT		  := CURSEUR( X );
          BAS		  : constant POINT		  := BR - PT( 16, 16 );				--| LA SECONDE FLECHE
          GLISSE		  : RECT;									--| L'INTERIEUR DE LA GLISSIERE
        begin
          if NOIR( TL.V + 7, TL.H + 7 ) /= ( X.ALLUME = UP_ARROW ) then return KO( "BARRE : LA PREMIERE FLECHE (ALLUMEE OU NON)" ); end if;
          if NOIR( BAS.V + 8, BAS.H + 7 ) /= ( X.ALLUME = DOWN_ARROW ) then return KO( "BARRE : LA SECONDE FLECHE (ALLUMEE OU NON)" ); end if;
          if not NOIR( TL.V, TL.H ) or not NOIR( BR.V - 1, BR.H - 1 ) then return KO( "BARRE : LES COINS" ); end if;
          if VERT then GLISSE := ( ( H => TL.H + 1, V => TL.V + 16 ), ( H => BR.H - 1, V => BR.V - 16 ) );
          else GLISSE := ( ( H => TL.H + 16, V => TL.V + 1 ), ( H => BR.H - 16, V => BR.V - 1 ) );
          end if;
          if not ACTIF then
            if NOIRS( I, GLISSE ) /= 0 then return KO( "BARRE INACTIVE : LA GLISSIERE N'EST PAS BLANCHE" ); end if;
          else
            if BORD( I, T ) /= POURTOUR( T ) or NOIRS( I, ( T.TOP_LEFT + PT( 1, 1 ), T.BOT_RIGHT - PT( 1, 1 ) ) ) /= 0 then
              return KO( "BARRE, VALEUR " & IMG( X.VAL ) & " DE " & IMG( X.MINI ) & " A " & IMG( X.MAXI )
                         & " : LE CURSEUR N'EST PAS EN " & IMG( T ) );
            end if;
            if VERT then
              if T.TOP_LEFT.V - GLISSE.TOP_LEFT.V >= 4
                 and then NOIRS( I, ( GLISSE.TOP_LEFT, ( H => GLISSE.BOT_RIGHT.H, V => T.TOP_LEFT.V ) ) ) = 0 then
                return KO( "BARRE : PAS DE GRIS AVANT LE CURSEUR" );
              end if;
              if GLISSE.BOT_RIGHT.V - T.BOT_RIGHT.V >= 4
                 and then NOIRS( I, ( ( H => GLISSE.TOP_LEFT.H, V => T.BOT_RIGHT.V ), GLISSE.BOT_RIGHT ) ) = 0 then
                return KO( "BARRE : PAS DE GRIS APRES LE CURSEUR" );
              end if;
            else
              if T.TOP_LEFT.H - GLISSE.TOP_LEFT.H >= 4
                 and then NOIRS( I, ( GLISSE.TOP_LEFT, ( H => T.TOP_LEFT.H, V => GLISSE.BOT_RIGHT.V ) ) ) = 0 then
                return KO( "BARRE : PAS DE GRIS AVANT LE CURSEUR" );
              end if;
              if GLISSE.BOT_RIGHT.H - T.BOT_RIGHT.H >= 4
                 and then NOIRS( I, ( ( H => T.BOT_RIGHT.H, V => GLISSE.TOP_LEFT.V ), GLISSE.BOT_RIGHT ) ) = 0 then
                return KO( "BARRE : PAS DE GRIS APRES LE CURSEUR" );
              end if;
            end if;
          end if;
        end;
    end case;
    return TRUE;
  end SONDE;

  function  PAREILLES ( A, B :IMAGE; NF :NUM_F; OU, QUOI :STRING ) return BOOLEAN is
  begin
    if A = B then return TRUE; end if;
    for V in A'RANGE( 1 ) loop
      for H in A'RANGE( 2 ) loop
        if A( V, H ) /= B( V, H ) then
          ECHEC( OU & " : F" & IMG( NF ) & " : " & QUOI & " (PREMIER PIXEL DIFFERENT EN " & IMG( PT( INTEGER( H ), INTEGER( V ) ) )
                 & ", CASE C" & IMG( 1 + INTEGER( H ) / LCASE + 3 * ( INTEGER( V ) / HCASE ) ) & ")" );
          return FALSE;
        end if;
      end loop;
    end loop;
    return FALSE;
  end PAREILLES;

--______________________________________________________________________________________________________________________
--        LE CONTROLE APRES CHAQUE OPERATION

  function  CONTROLE ( OU :STRING ) return BOOLEAN is							--| FAUX AU PREMIER ECART (UNE LIGNE D'ECHEC)
    B1, B2, B3, B4		  : BOOLEAN		  := TRUE;
    function  KO ( S :STRING ) return BOOLEAN is
    begin
      ECHEC( OU & " : " & S );
      return FALSE;
    end KO;

    function  LES_PORTS return BOOLEAN is								--| LE PORT COURANT ET LES PORTS DES FENETRES
    begin
    if GET_PORT /= PORT_AVANT then
      SET_PORT( PORT_AVANT );
      return KO( "LE PORT COURANT A CHANGE" );
    end if;

    for NF in NUM_F loop
      declare
        P			  : constant GRAF_PORT	  := PORT_OF( F( NF ).W );
        E			  : constant ETAT_PORT	  := ETAT_DE( P );
        A			  : ETAT_PORT		  renames F( NF ).AVANT;
      begin
        if E.STYLO /= A.STYLO then
          if E.STYLO.PN_LOC /= A.STYLO.PN_LOC then return KO( "F" & IMG( NF ) & " : LE STYLO DU PORT A BOUGE, EN " & IMG( E.STYLO.PN_LOC ) ); end if;
          return KO( "F" & IMG( NF ) & " : LE STYLO DU PORT A CHANGE (TAILLE, MODE OU MOTIF)" );
        end if;
        if E.POLICE /= A.POLICE or E.TAILLE /= A.TAILLE or E.STYLE_TEXTE /= A.STYLE_TEXTE or E.MODE_TEXTE /= A.MODE_TEXTE then
          return KO( "F" & IMG( NF ) & " : LA POLICE DU PORT A CHANGE (POLICE " & IMG( E.POLICE ) & " AU LIEU DE " & IMG( A.POLICE )
                     & ", TAILLE " & IMG( E.TAILLE ) & " AU LIEU DE " & IMG( A.TAILLE ) & ")" );
        end if;
        if E.FOND /= A.FOND then return KO( "F" & IMG( NF ) & " : LE MOTIF DU FOND DU PORT A CHANGE" ); end if;
        if not EQUAL_RGN( P.all.all.O.CLIP_RGN, F( NF ).DECOUPE ) then
          return KO( "F" & IMG( NF ) & " : LA DECOUPE DU PORT A CHANGE" );
        end if;
      end;
    end loop;
    return TRUE;
    end LES_PORTS;

    function  LES_LISTES return BOOLEAN is								--| LA LISTE ET LES CHAMPS
    begin
    for NF in NUM_F loop
      declare
        C			  : CONTROL		  := CONTROL_LIST_OF( F( NF ).W );
        K			  : NATURAL		  := SUIVANT( NF, NATURAL'LAST );
        N			  : NATURAL		  := 0;
        T			  : STR255;
      begin
        while K /= 0 loop
          N := N + 1;
          if C /= F( NF ).K( K ).C then
            return KO( "F" & IMG( NF ) & " : LE CONTROLE" & NATURAL'IMAGE( N ) & " DE LA LISTE N'EST PAS " & NOM( NF, K ) );
          end if;
          declare
            X		  : FICHE			  renames F( NF ).K( K );
            S		  : constant STRING		  := TITRE( X.TITRE );
          begin
            if GET_CTL_VALUE( C ) /= X.VAL or GET_CTL_MIN( C ) /= X.MINI or GET_CTL_MAX( C ) /= X.MAXI then
              return KO( NOM( NF, K ) & " : VALEUR " & IMG( GET_CTL_VALUE( C ) ) & " DE " & IMG( GET_CTL_MIN( C ) ) & " A "
                         & IMG( GET_CTL_MAX( C ) ) & ", ATTENDU " & IMG( X.VAL ) & " DE " & IMG( X.MINI ) & " A " & IMG( X.MAXI ) );
            end if;
            if BOX_OF( C ) /= X.B then return KO( NOM( NF, K ) & " : CADRE " & IMG( BOX_OF( C ) ) & ", ATTENDU " & IMG( X.B ) ); end if;
            if WINDOW_OF( C ) /= F( NF ).W then return KO( NOM( NF, K ) & " : WINDOW_OF" ); end if;
            if GET_C_REF_CON( C ) /= X.REF then return KO( NOM( NF, K ) & " : GET_C_REF_CON" ); end if;
            if SYSTEM."/="( GET_CTL_ACTION( C ), X.ACT ) then return KO( NOM( NF, K ) & " : GET_CTL_ACTION" ); end if;
            T.LEN := 77;
            GET_C_TITLE( C, T );
            if INTEGER( T.LEN ) /= S'LENGTH or else T.S( 1 .. S'LENGTH ) /= S then
              return KO( NOM( NF, K ) & " : GET_C_TITLE, LONGUEUR " & IMG( INTEGER( T.LEN ) ) & " AU LIEU DE " & IMG( INTEGER'( S'LENGTH ) ) );
            end if;
            if TEST_CONTROL( C, ( H => ( X.B.TOP_LEFT.H + X.B.BOT_RIGHT.H ) / 2, V => ( X.B.TOP_LEFT.V + X.B.BOT_RIGHT.V ) / 2 ) )
               /= PARTIE( X, ( H => ( X.B.TOP_LEFT.H + X.B.BOT_RIGHT.H ) / 2, V => ( X.B.TOP_LEFT.V + X.B.BOT_RIGHT.V ) / 2 ) )
               and X.VU then
              return KO( NOM( NF, K ) & " : TEST_CONTROL AU CENTRE" );
            end if;
            if not X.VU and then TEST_CONTROL( C, X.B.TOP_LEFT + PT( 1, 1 ) ) /= NOTHING then
              return KO( NOM( NF, K ) & " : TEST_CONTROL D'UN CONTROLE CACHE NE REND PAS NOTHING" );
            end if;
          end;
          C := NEXT_OF( C );
          K := SUIVANT( NF, F( NF ).K( K ).AGE );
        end loop;
        if EN_POIGNEE( C ) /= null then
          return KO( "F" & IMG( NF ) & " : LA LISTE A PLUS DE" & NATURAL'IMAGE( N ) & " CONTROLE(S)" );
        end if;
      end;
    end loop;
    return TRUE;
    end LES_LISTES;

    function  LES_ECRANS return BOOLEAN is								--| L'ECRAN : LA FENETRE DE L'OPERATION ; LES
    begin												--| AUTRES UNE FOIS SUR HUIT (C'EST LA LECTURE
    NB_CONTROLES := NB_CONTROLES + 1;									--| DE L'ECRAN QUI PREND LE TEMPS)
    for NF in NUM_F loop
    if TOUCHEE = 0 or TOUCHEE = 99 or TOUCHEE = NF or NB_CONTROLES mod 8 = 0 then
      PHOTO( NF, IM_OP );
    begin
      SERVIR_VITE;
      PHOTO( NF, IM_MAJ );
      REDESSINE( NF );
      PHOTO( NF, IM_TOUT );
      REGLE( NF, FALSE );
      REDESSINE( NF );
      PHOTO( NF, IM_NET );
      REGLE( NF, BIZARRE );
      if BIZARRE then REDESSINE( NF ); end if;
      if not PAREILLES( IM_TOUT, IM_NET, NF, OU, "LE TRACE COMPLET DEPEND DU STYLO OU DE LA POLICE DU PORT" ) then return FALSE; end if;
      if not PAREILLES( IM_OP, IM_NET, NF, OU, "L'ECRAN APRES L'OPERATION N'EST PAS CELUI D'UN TRACE COMPLET" ) then return FALSE; end if;
      if not PAREILLES( IM_MAJ, IM_NET, NF, OU, "L'ECRAN APRES LA MISE A JOUR N'EST PAS CELUI D'UN TRACE COMPLET" ) then return FALSE; end if;
      for NC in NUM_C loop
        if not SONDE( NF, NC, IM_NET, OU ) then return FALSE; end if;
      end loop;
      if F( NF ).ATTEND_MAJ and F( NF ).MAJ = 0 then
        return KO( "F" & IMG( NF ) & " : L'OPERATION A EFFACE UN CONTROLE SANS DEMANDER DE MISE A JOUR" );
      end if;
    end;
    end if;
    end loop;
    SERVIR_VITE;
    return TRUE;
    end LES_ECRANS;

    function  LES_POINTS return BOOLEAN is								--| FIND_CONTROL
    begin
    for NF in NUM_F loop
      declare
        SAUVE		  : constant GRAF_PORT	  := GET_PORT;
        P			  : POINT;
        C			  : CONTROL;
        Z, ZA		  : CONTROL_PART;
        KA		  : NATURAL;
        OK		  : BOOLEAN;
      begin
        for N in 1 .. 12 loop
          P := PT( INTEGER( ENTRE( -3, LARG + 2 ) ), INTEGER( ENTRE( -3, HAUT + 2 ) ) );
          TOUCHE( NF, P, KA, ZA );
          FIND_CONTROL( P, F( NF ).W, C, Z );
          if KA = 0 then OK := EN_POIGNEE( C ) = null and Z = NOTHING;
          else OK := C = F( NF ).K( KA ).C and Z = ZA;
          end if;
          if not OK then
            return KO( "F" & IMG( NF ) & " : FIND_CONTROL EN " & IMG( P ) & " REND " & CONTROL_PART'IMAGE( Z ) & ", ATTENDU "
                       & CONTROL_PART'IMAGE( ZA ) & " DE C" & IMG( KA ) );
          end if;
        end loop;
        if GET_PORT /= SAUVE then return KO( "FIND_CONTROL A CHANGE LE PORT COURANT" ); end if;
      end;
    end loop;
    return TRUE;
    end LES_POINTS;

  begin
    B1 := LES_PORTS;										--| UNE LIGNE D'ECHEC AU PLUS PAR SORTE DE
    begin												--| CONTROLE ; L'ECRAN N'EST COMPARE QUE SI LA
      B2 := LES_LISTES;										--| LISTE EST CELLE DU MODELE
    exception
      when others => B2 := KO( "EXCEPTION EN LISANT LA LISTE ET LES CHAMPS DES CONTROLES" );
    end;
    if B2 then
      begin
        B3 := LES_ECRANS;
      exception
        when others => B3 := KO( "EXCEPTION EN RETRACANT LES CONTROLES" );
      end;
      begin
        B4 := LES_POINTS;
      exception
        when others => B4 := KO( "EXCEPTION DANS FIND_CONTROL" );
      end;
    end if;
    SET_PORT( PORT_AVANT );
    return B1 and B2 and B3 and B4;
  end CONTROLE;

  procedure CONTROLE ( OU :STRING ) is
    B			  : BOOLEAN;
  begin
    B := CONTROLE( OU );
  end CONTROLE;

--______________________________________________________________________________________________________________________
--        LES OPERATIONS, SUR LE SYSTEME ET SUR LE MODELE

  procedure BORNE ( X :in out FICHE ) is
  begin
    if X.VAL > X.MAXI then X.VAL := X.MAXI; end if;
    if X.VAL < X.MINI then X.VAL := X.MINI; end if;
  end BORNE;

  procedure CREE ( NF :NUM_F; NC :NUM_C; GENRE :VARIANT; B :RECT; T :NUM_TITRE; VU :BOOLEAN; VAL, MINI, MAXI :SHORT ) is
    X			  : FICHE			  renames F( NF ).K( NC );
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    AGES := AGES + 1;
    X := ( TRUE, EN_CONTROLE( null ), GENRE, B, VU, NOTHING, VAL, MINI, MAXI, T, null, SYSTEM.NULL_ADDRESS, AGES );
    BORNE( X );
    X.C := NEW_CONTROL( F( NF ).W, B, TITRE( T ), GENRE, VU, VAL, MINI, MAXI );
  end CREE;

  procedure DETRUIT ( NF :NUM_F; NC :NUM_C ) is
    X			  : FICHE			  renames F( NF ).K( NC );
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    F( NF ).ATTEND_MAJ := X.VU;
    X.LA := FALSE;
    DISPOSE_CONTROL( X.C );
    VERIFIE( EN_POIGNEE( X.C ) = null, "DISPOSE_CONTROL( " & NOM( NF, NC ) & " ) N'A PAS REMIS SON ARGUMENT A NUL" );
  end DETRUIT;

  procedure CACHE ( NF :NUM_F; NC :NUM_C ) is
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    F( NF ).ATTEND_MAJ := F( NF ).K( NC ).VU;
    F( NF ).K( NC ).VU := FALSE;
    HIDE_CONTROL( F( NF ).K( NC ).C );
  end CACHE;

  procedure MONTRE ( NF :NUM_F; NC :NUM_C ) is
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    F( NF ).K( NC ).VU := TRUE;
    SHOW_CONTROL( F( NF ).K( NC ).C );
  end MONTRE;

  procedure ALLUME ( NF :NUM_F; NC :NUM_C; Z :CONTROL_PART ) is
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    F( NF ).K( NC ).ALLUME := Z;
    HILITE_CONTROL( F( NF ).K( NC ).C, Z );
  end ALLUME;

  procedure VALEUR ( NF :NUM_F; NC :NUM_C; V :SHORT ) is
    X			  : FICHE			  renames F( NF ).K( NC );
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    X.VAL := V; BORNE( X );
    SET_CTL_VALUE( X.C, V );
  end VALEUR;

  procedure MINIMUM ( NF :NUM_F; NC :NUM_C; V :SHORT ) is
    X			  : FICHE			  renames F( NF ).K( NC );
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    if V > X.MAXI then X.MINI := X.MAXI; else X.MINI := V; end if;
    if X.VAL < X.MINI then X.VAL := X.MINI; end if;
    SET_CTL_MIN( X.C, V );
  end MINIMUM;

  procedure MAXIMUM ( NF :NUM_F; NC :NUM_C; V :SHORT ) is
    X			  : FICHE			  renames F( NF ).K( NC );
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    if V < X.MINI then X.MAXI := X.MINI; else X.MAXI := V; end if;
    if X.VAL > X.MAXI then X.VAL := X.MAXI; end if;
    SET_CTL_MAX( X.C, V );
  end MAXIMUM;

  procedure INTITULE ( NF :NUM_F; NC :NUM_C; T :NUM_TITRE ) is
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    F( NF ).K( NC ).TITRE := T;
    SET_C_TITLE( F( NF ).K( NC ).C, TITRE( T ) );
  end INTITULE;

  procedure DEPLACE ( NF :NUM_F; NC :NUM_C; P :POINT ) is
    X			  : FICHE			  renames F( NF ).K( NC );
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    F( NF ).ATTEND_MAJ := X.VU;
    X.B := ( P, P + ( X.B.BOT_RIGHT - X.B.TOP_LEFT ) );
    MOVE_CONTROL( X.C, P );
  end DEPLACE;

  procedure RETAILLE ( NF :NUM_F; NC :NUM_C; L, H :SHORT ) is
    X			  : FICHE			  renames F( NF ).K( NC );
  begin
    if TOUCHEE = 0 then TOUCHEE := NF; elsif TOUCHEE /= NF then TOUCHEE := 99; end if;
    F( NF ).ATTEND_MAJ := X.VU;
    X.B.BOT_RIGHT := X.B.TOP_LEFT + ( H => L, V => H );
    SIZE_CONTROL( X.C, L, H );
  end RETAILLE;

  procedure OUVRE is										--| LES DEUX FENETRES, VIDES
  begin
    for NF in NUM_F loop
      F( NF ).W := NEW_WINDOW( ( PT( 20 + ( NF - 1 ) * 350, 60 ), PT( 20 + ( NF - 1 ) * 350 + LARG, 60 + HAUT ) ),
                               "F" & IMG( NF ), TRUE, DOCUMENT_NO_GROW, NO_WINDOW, TRUE, null );
      for NC in NUM_C loop
        F( NF ).K( NC ).LA := FALSE;
      end loop;
      if F( NF ).DECOUPE = null then F( NF ).DECOUPE := NEW_RGN; end if;
      SET_PORT( PORT_OF( F( NF ).W ) );
      CLIP_RECT( CADRE );
      F( NF ).MAJ := 0; F( NF ).ATTEND_MAJ := FALSE;
    end loop;
    SET_PORT( GET_W_MGR_PORT );
    SERVIR;
  end OUVRE;

  procedure FERME is
  begin
    SET_PORT( GET_W_MGR_PORT );
    for NF in NUM_F loop
      if F( NF ).W /= NO_WINDOW then
        DISPOSE_WINDOW( F( NF ).W );
        F( NF ).W := NO_WINDOW;
      end if;
    end loop;
    SET_PORT( GET_W_MGR_PORT );
    SERVIR;
  end FERME;

  procedure DEBUT is										--| LES FENETRES RESTEES D'UNE SCENE EN ECHEC
  begin												--| SONT DETRUITES
    for K in 1 .. 30 loop
      exit when FRONT_WINDOW = NO_WINDOW;
      declare
        W			  : WINDOW		  := FRONT_WINDOW;
      begin
        DISPOSE_WINDOW( W );
      exception
        when others => exit;
      end;
    end loop;
    for NF in NUM_F loop
      F( NF ).W := NO_WINDOW;
    end loop;
    SET_PORT( GET_W_MGR_PORT );
    SERVIR;
  end DEBUT;

--______________________________________________________________________________________________________________________
--        L'ACTION DE TRACK_CONTROL (DE NIVEAU PAQUETAGE : ELLE EST APPELEE PAR SON ADRESSE)

  procedure MON_ACTION ( C :CONTROL; Z :CONTROL_PART ) is
  begin
    APPELS_ACTION := APPELS_ACTION + 1;
    DERNIER_C := C; DERNIERE_P := Z;
    if APPELS_ACTION = 3 then										--| LE BOUTON EST-IL ALLUME PENDANT LE SUIVI ?
      declare
        SAUVE		  : constant GRAF_PORT	  := GET_PORT;
      begin
        SET_PORT( PORT_OF( WINDOW_OF( C ) ) );
        ALLUME_PENDANT := GET_PIXEL( SONDE_PENDANT.H, SONDE_PENDANT.V );
        SET_PORT( SAUVE );
      end;
    end if;
    if ACTION_AVANCE then SET_CTL_VALUE( C, GET_CTL_VALUE( C ) + 1 ); end if;
    if ACTION_CHANGE_PORT then SET_PORT( GET_W_MGR_PORT ); end if;						--| UNE ACTION QUI NE REND PAS LE PORT
  end MON_ACTION;

--______________________________________________________________________________________________________________________
--        LA ZONE SERREE

  function  GAGNE_DE_LA_PLACE ( NEED :SBYTES ) return SBYTES is						--| LA PROCEDURE DE GAIN DE PLACE DE LA ZONE (DE
    T			  : SBYTES;								--| NIVEAU PAQUETAGE : APPELEE PAR SON ADRESSE) :
  begin												--| ELLE REND LE COUSSIN
    if COUSSIN = null or else COUSSIN = GZ_SAVE_HND then
      return 0;
    end if;
    T := GET_HANDLE_SIZE( COUSSIN );
    DISPOS_HANDLE( COUSSIN );
    return T;
  end GAGNE_DE_LA_PLACE;

  procedure CALIBRE is										--| COMBIEN LAISSER POUR QU'IL RESTE UN SEUL
    N			  : LONG;									--| EN-TETE LIBRE APRES LE COUSSIN
    H			  : MEMORY.HDL;
    L0, L1		  : SBYTES;
  begin
    L0 := FREE_MEM;
    H := NEW_HANDLE( 0 );
    L1 := FREE_MEM;
    DISPOS_HANDLE( H );
    DIT( "  (UN BLOC SANS DONNEES PREND" & SBYTES'IMAGE( L0 - L1 ) & " OCTETS)" );
    for K in 0 .. 6 loop
      MAX_MEM( N );
      begin
        H := NEW_HANDLE( N - LONG( K ) * 128 );
        L1 := FREE_MEM;
        DISPOS_HANDLE( H );
        if L1 > 0 then
          RESTE_ARME := LONG( K ) * 128;
          DIT( "  (COUSSIN : LA PLACE CONTIGUE MOINS" & LONG'IMAGE( RESTE_ARME ) & " BITS LAISSE" & SBYTES'IMAGE( L1 ) & " OCTETS LIBRES)" );
          return;
        end if;
      exception
        when others => null;
      end;
    end loop;
    RESTE_ARME := 1024;
  end CALIBRE;

  procedure ARME ( H :MEMORY.HDL ) is									--| NE LAISSER QUE DEUX EN-TETES LIBRES, L'UN
    N			  : LONG;									--| SOUS LE BLOC DE H, L'AUTRE AU-DESSUS
    K			  : NATURAL		  := 0;
  begin
    if COUSSIN /= null then DISPOS_HANDLE( COUSSIN ); end if;
    if H = null then return; end if;
    MAX_MEM( N );
    for I in 1 .. NB_RESERVES loop
      if RESERVES( I ) /= null and then DIFF_ADDRESS( H.all, RESERVES( I ).all ) > 0 then
        K := I;
        exit;
      end if;
    end loop;
    if K = 0 then return; end if;
    COUSSIN := NEW_HANDLE( N - RESTE_ARME );
    DISPOS_HANDLE( RESERVES( K ) );
    ARMEMENTS := ARMEMENTS + 1;
  end ARME;

  procedure DESARME is
  begin
    if COUSSIN /= null then DISPOS_HANDLE( COUSSIN ); end if;
  end DESARME;

--______________________________________________________________________________________________________________________
--        SCENE 1

  procedure LISTE_ET_MEMOIRE is
    LIBRE0, LIBRE1		  : SBYTES;
    C			  : CONTROL;
    N			  : LONG;
  begin
    SCENE( 1, "LA LISTE ET LA MEMOIRE : NEW_CONTROL, DISPOSE_CONTROL, KILL_CONTROLS, GET_NEW_CONTROL" );
    DEBUT;
    OUVRE;
    PREPARE( 0, FALSE );
    CREE( 1, 1, PUSH_BUTTON, RC( 10, 10, 80, 30 ), 2, TRUE, 0, 0, 1 );	        CONTROLE( "NEW_CONTROL C1" );
    PREPARE( 0, FALSE );
    CREE( 1, 2, CHECK_BOX, RC( 114, 10, 194, 26 ), 3, TRUE, 1, 0, 1 );	        CONTROLE( "NEW_CONTROL C2" );
    PREPARE( 0, FALSE );
    CREE( 1, 3, SCROLL_BAR, RC( 218, 4, 234, 64 ), 1, TRUE, 3, 0, 10 );	        CONTROLE( "NEW_CONTROL C3" );
    PREPARE( 0, FALSE );
    CREE( 1, 4, RADIO_BUTTON, RC( 10, 80, 90, 96 ), 5, TRUE, 0, 0, 1 );	        CONTROLE( "NEW_CONTROL C4" );
    PREPARE( 0, FALSE );
    CREE( 1, 5, SCROLL_BAR, RC( 110, 90, 200, 106 ), 1, FALSE, 0, 0, 0 );	        CONTROLE( "NEW_CONTROL C5, CACHE" );
    PREPARE( 0, FALSE ); DETRUIT( 1, 3 );  CONTROLE( "DISPOSE_CONTROL C3, AU MILIEU DE LA LISTE" );
    PREPARE( 0, FALSE ); DETRUIT( 1, 5 );  CONTROLE( "DISPOSE_CONTROL C5, LE PREMIER DE LA LISTE" );
    PREPARE( 0, FALSE ); DETRUIT( 1, 1 );  CONTROLE( "DISPOSE_CONTROL C1, LE DERNIER DE LA LISTE" );
    PREPARE( 2, FALSE );
    for NC in NUM_C loop
      F( 1 ).ATTEND_MAJ := F( 1 ).ATTEND_MAJ or ( F( 1 ).K( NC ).LA and then F( 1 ).K( NC ).VU );
      F( 1 ).K( NC ).LA := FALSE;
    end loop;
    KILL_CONTROLS( F( 1 ).W );	   CONTROLE( "KILL_CONTROLS" );
    PREPARE( 0, FALSE );										--| DES ARGUMENTS NULS
    C := EN_CONTROLE( null );
    begin DISPOSE_CONTROL( C );	 exception when others => ECHEC( "DISPOSE_CONTROL D'UN CONTROLE NUL LEVE UNE EXCEPTION" ); end;
    begin KILL_CONTROLS( NO_WINDOW );	 exception when others => ECHEC( "KILL_CONTROLS( NO_WINDOW ) LEVE UNE EXCEPTION" ); end;
    begin DRAW_CONTROLS( NO_WINDOW );	 exception when others => ECHEC( "DRAW_CONTROLS( NO_WINDOW ) LEVE UNE EXCEPTION" ); end;
    begin HILITE_CONTROL( C, INACTIVE ); exception when others => ECHEC( "HILITE_CONTROL D'UN CONTROLE NUL LEVE UNE EXCEPTION" ); end;
    CONTROLE( "DES ARGUMENTS NULS" );
    begin
      C := GET_NEW_CONTROL( 128, F( 1 ).W );
      VERIFIE( EN_POIGNEE( C ) = null, "GET_NEW_CONTROL NE REND PAS UN CONTROLE NUL" );
    exception
      when others => ECHEC( "GET_NEW_CONTROL LEVE UNE EXCEPTION" );
    end;
    begin
      C := NEW_CONTROL( NO_WINDOW, RC( 10, 10, 80, 30 ), "Sans fenetre", PUSH_BUTTON );
      VERIFIE( EN_POIGNEE( C ) = null, "NEW_CONTROL( NO_WINDOW ) NE REND PAS UN CONTROLE NUL" );
    exception
      when others => ECHEC( "NEW_CONTROL( NO_WINDOW ) LEVE UNE EXCEPTION" );
    end;
    CONTROLE( "GET_NEW_CONTROL, NEW_CONTROL( NO_WINDOW )" );

    MAX_MEM( N );											--| LA MEMOIRE : VINGT TOURS
    LIBRE0 := FREE_MEM;
    for TOUR in 1 .. 20 loop
      PREPARE( 0, FALSE );
      CREE( 1, 1, PUSH_BUTTON, RC( 10, 10, 80, 30 ), 4, TRUE, 0, 0, 1 );
      CREE( 1, 3, SCROLL_BAR, RC( 218, 4, 234, 64 ), 1, TRUE, 3, 0, 10 );
      CREE( 1, 4, RADIO_BUTTON, RC( 10, 80, 90, 96 ), 5, FALSE, 0, 0, 1 );
      INTITULE( 1, 4, 6 );
      DETRUIT( 1, 3 ); DETRUIT( 1, 1 ); DETRUIT( 1, 4 );
      SERVIR;
    end loop;
    MAX_MEM( N );
    LIBRE1 := FREE_MEM;
    if LIBRE1 < LIBRE0 then ECHEC_DIT( "VINGT FOIS TROIS CONTROLES CREES ET DETRUITS :" & SBYTES'IMAGE( LIBRE0 - LIBRE1 ) & " OCTETS PERDUS" ); end if;
    PREPARE( 0, FALSE ); CONTROLE( "APRES LES VINGT TOURS" );

    LIBRE0 := FREE_MEM;
    for TOUR in 1 .. 20 loop
      PREPARE( 0, FALSE );
      CREE( 2, 1, PUSH_BUTTON, RC( 10, 10, 80, 30 ), 4, TRUE, 0, 0, 1 );
      CREE( 2, 3, SCROLL_BAR, RC( 218, 4, 234, 64 ), 1, TRUE, 3, 0, 10 );
      CREE( 2, 5, CHECK_BOX, RC( 114, 80, 194, 96 ), 3, TRUE, 1, 0, 1 );
      for NC in NUM_C loop
        F( 2 ).K( NC ).LA := FALSE;
      end loop;
      KILL_CONTROLS( F( 2 ).W );
      SERVIR;
    end loop;
    MAX_MEM( N );
    LIBRE1 := FREE_MEM;
    if LIBRE1 < LIBRE0 then ECHEC_DIT( "VINGT FOIS TROIS CONTROLES CREES PUIS KILL_CONTROLS :" & SBYTES'IMAGE( LIBRE0 - LIBRE1 ) & " OCTETS PERDUS" ); end if;
    PREPARE( 0, FALSE ); CONTROLE( "APRES LES VINGT KILL_CONTROLS" );

    FERME;
    MAX_MEM( N );
    LIBRE0 := FREE_MEM;
    for TOUR in 1 .. 10 loop										--| UNE FENETRE DETRUITE AVEC SES CONTROLES
      OUVRE;
      PREPARE( 0, FALSE );
      CREE( 1, 1, PUSH_BUTTON, RC( 10, 10, 80, 30 ), 4, TRUE, 0, 0, 1 );
      CREE( 1, 3, SCROLL_BAR, RC( 218, 4, 234, 64 ), 1, TRUE, 3, 0, 10 );
      CREE( 1, 5, CHECK_BOX, RC( 114, 80, 194, 96 ), 3, TRUE, 1, 0, 1 );
      FERME;
    end loop;
    MAX_MEM( N );
    LIBRE1 := FREE_MEM;
    if LIBRE1 < LIBRE0 then ECHEC_DIT( "DIX FENETRES DETRUITES AVEC TROIS CONTROLES :" & SBYTES'IMAGE( LIBRE0 - LIBRE1 ) & " OCTETS PERDUS" ); end if;
  end LISTE_ET_MEMOIRE;

--______________________________________________________________________________________________________________________
--        SCENE 2

  procedure TRACE_ET_PORT is
    SAUVE			  : GRAF_PORT;
    X			  : IMAGE;
  begin
    SCENE( 2, "LE TRACE : LE PORT, LA DECOUPE, LE STYLO, LA POLICE, LES CASES ET LES RONDS" );
    DEBUT;
    OUVRE;
    for COURANT in 0 .. 2 loop									--| LE PORT COURANT N'EST PAS TOUJOURS CELUI
      for DROLE in BOOLEAN loop									--| DE LA FENETRE DU CONTROLE
        declare
          OU		  : constant STRING		  := "PORT COURANT" & INTEGER'IMAGE( COURANT ) & ", STYLO ET POLICE "
                                                                 & BOOLEAN'IMAGE( DROLE ) & " : ";
        begin
          PREPARE( COURANT, DROLE );
          CREE( 1, 1, PUSH_BUTTON, RC( 6, 10, 96, 34 ), 3, TRUE, 0, 0, 1 );	   exit when not CONTROLE( OU & "NEW_CONTROL BOUTON" );
          PREPARE( COURANT, DROLE );
          CREE( 1, 2, CHECK_BOX, RC( 110, 10, 200, 28 ), 3, TRUE, 1, 0, 1 );	   exit when not CONTROLE( OU & "NEW_CONTROL CASE COCHEE" );
          PREPARE( COURANT, DROLE );
          CREE( 1, 3, RADIO_BUTTON, RC( 214, 10, 304, 28 ), 5, TRUE, 1, 0, 1 );	   exit when not CONTROLE( OU & "NEW_CONTROL ROND MARQUE" );
          PREPARE( COURANT, DROLE );
          CREE( 1, 4, SCROLL_BAR, RC( 10, 76, 26, 136 ), 1, TRUE, 5, 0, 10 );	   exit when not CONTROLE( OU & "NEW_CONTROL BARRE" );
          PREPARE( COURANT, DROLE ); ALLUME( 1, 1, BUTTON_OR_BOX );  exit when not CONTROLE( OU & "HILITE_CONTROL BOUTON" );
          PREPARE( COURANT, DROLE ); ALLUME( 1, 1, NOTHING );        exit when not CONTROLE( OU & "HILITE_CONTROL BOUTON, ETEINT" );
          PREPARE( COURANT, DROLE ); INTITULE( 1, 1, 4 );	         exit when not CONTROLE( OU & "SET_C_TITLE BOUTON" );
          PREPARE( COURANT, DROLE ); INTITULE( 1, 1, 6 );	         exit when not CONTROLE( OU & "SET_C_TITLE BOUTON, TITRE TROP LONG" );
          PREPARE( COURANT, DROLE );									--| UNE TRANCHE DE CHAINE : SES BORNES NE
          declare											--| PARTENT PAS DE 1
            X		  : constant STRING		  := "..OK..";
          begin
            F( 1 ).K( 1 ).TITRE := 2; TOUCHEE := 1;
            SET_C_TITLE( F( 1 ).K( 1 ).C, X( 3 .. 4 ) );
          end;
          exit when not CONTROLE( OU & "SET_C_TITLE BOUTON, D'UNE TRANCHE DE CHAINE" );
          PREPARE( COURANT, DROLE ); INTITULE( 1, 2, 6 );	         exit when not CONTROLE( OU & "SET_C_TITLE CASE, TITRE TROP LONG" );
          PREPARE( COURANT, DROLE ); ALLUME( 1, 2, BUTTON_OR_BOX );  exit when not CONTROLE( OU & "HILITE_CONTROL CASE" );
          PREPARE( COURANT, DROLE ); ALLUME( 1, 2, INACTIVE );       exit when not CONTROLE( OU & "HILITE_CONTROL CASE COCHEE, INACTIVE" );
          PREPARE( COURANT, DROLE ); VALEUR( 1, 2, 0 );	         exit when not CONTROLE( OU & "SET_CTL_VALUE CASE INACTIVE, 0" );
          PREPARE( COURANT, DROLE ); ALLUME( 1, 3, BUTTON_OR_BOX );  exit when not CONTROLE( OU & "HILITE_CONTROL ROND MARQUE" );
          PREPARE( COURANT, DROLE ); VALEUR( 1, 3, 0 );	         exit when not CONTROLE( OU & "SET_CTL_VALUE ROND ALLUME, 0" );
          PREPARE( COURANT, DROLE ); ALLUME( 1, 3, INACTIVE );       exit when not CONTROLE( OU & "HILITE_CONTROL ROND, INACTIF" );
          PREPARE( COURANT, DROLE ); ALLUME( 1, 4, UP_ARROW );       exit when not CONTROLE( OU & "HILITE_CONTROL BARRE, PREMIERE FLECHE" );
          PREPARE( COURANT, DROLE ); ALLUME( 1, 4, DOWN_ARROW );     exit when not CONTROLE( OU & "HILITE_CONTROL BARRE, SECONDE FLECHE" );
          PREPARE( COURANT, DROLE ); VALEUR( 1, 4, 9 );	         exit when not CONTROLE( OU & "SET_CTL_VALUE BARRE, FLECHE ALLUMEE" );
          PREPARE( COURANT, DROLE ); ALLUME( 1, 4, INACTIVE );       exit when not CONTROLE( OU & "HILITE_CONTROL BARRE, INACTIVE" );
          PREPARE( COURANT, DROLE ); CACHE( 1, 4 );	         exit when not CONTROLE( OU & "HIDE_CONTROL BARRE" );
          PREPARE( COURANT, DROLE ); ALLUME( 1, 4, NOTHING );        exit when not CONTROLE( OU & "HILITE_CONTROL BARRE CACHEE" );
          PREPARE( COURANT, DROLE ); MONTRE( 1, 4 );	         exit when not CONTROLE( OU & "SHOW_CONTROL BARRE" );
          PREPARE( COURANT, DROLE );
          for NC in 1 .. 4 loop
            F( 1 ).K( NC ).LA := FALSE;
          end loop;
          F( 1 ).ATTEND_MAJ := TRUE;
          KILL_CONTROLS( F( 1 ).W );			         exit when not CONTROLE( OU & "KILL_CONTROLS" );
        end;
      end loop;
    end loop;

    DEBUT;											--| LA DECOUPE DU PORT EST RESPECTEE
    OUVRE;
    PREPARE( 1, FALSE );
    CREE( 1, 1, PUSH_BUTTON, RC( 6, 10, 96, 34 ), 3, TRUE, 0, 0, 1 );
    CREE( 1, 2, CHECK_BOX, RC( 110, 10, 200, 28 ), 3, TRUE, 0, 0, 1 );
    CREE( 1, 4, SCROLL_BAR, RC( 10, 76, 26, 136 ), 1, TRUE, 5, 0, 10 );
    CONTROLE( "TROIS CONTROLES" );
    PHOTO( 1, IM_OP );
    SAUVE := GET_PORT;
    SET_PORT( PORT_OF( F( 1 ).W ) );
    CLIP_RECT( RC( 0, 150, LARG, HAUT ) );								--| AUCUN CONTROLE N'EST DANS LA DECOUPE
    HILITE_CONTROL( F( 1 ).K( 1 ).C, BUTTON_OR_BOX );
    HILITE_CONTROL( F( 1 ).K( 2 ).C, BUTTON_OR_BOX );
    HILITE_CONTROL( F( 1 ).K( 4 ).C, INACTIVE );
    SET_CTL_VALUE( F( 1 ).K( 2 ).C, 1 );
    SET_C_TITLE( F( 1 ).K( 1 ).C, "Autre" );
    HIDE_CONTROL( F( 1 ).K( 2 ).C );
    PHOTO( 1, X );
    VERIFIE( EQUAL_RGN( PORT_OF( F( 1 ).W ).all.all.O.CLIP_RGN, F( 1 ).DECOUPE ) = FALSE, "(LE BANC : LA DECOUPE)" );
    VERIFIE( X = IM_OP, "DES CONTROLES HORS DE LA DECOUPE DU PORT ONT ETE DESSINES OU EFFACES" );
    declare
      R			  : RGN_HDL		  := NEW_RGN;
    begin
      RECT_RGN( R, RC( 0, 150, LARG, HAUT ) );
      VERIFIE( EQUAL_RGN( PORT_OF( F( 1 ).W ).all.all.O.CLIP_RGN, R ), "LA DECOUPE DU PORT A CHANGE (ELLE EXCLUAIT LES CONTROLES)" );
      DISPOSE_RGN( R );
    end;
    CLIP_RECT( CADRE );
    SET_PORT( SAUVE );
    F( 1 ).K( 1 ).ALLUME := BUTTON_OR_BOX; F( 1 ).K( 2 ).ALLUME := BUTTON_OR_BOX; F( 1 ).K( 4 ).ALLUME := INACTIVE;
    F( 1 ).K( 2 ).VAL := 1; F( 1 ).K( 2 ).VU := FALSE;
    F( 1 ).K( 1 ).TITRE := 5;
    SET_C_TITLE( F( 1 ).K( 1 ).C, TITRE( 5 ) );
    SERVIR;
    REDESSINE( 1 );
    PREPARE( 1, FALSE ); CONTROLE( "APRES LA DECOUPE" );

    PREPARE( 1, FALSE );										--| HILITE_CONTROL SANS CHANGEMENT : PAS DE
    SAUVE := GET_PORT;										--| TRACE (INSIDE MACINTOSH I-322)
    SET_PORT( PORT_OF( F( 1 ).W ) );
    ERASE_RECT( RC( 8, 12, 94, 32 ) );									--| LE BOUTON ALLUME, BLANCHI
    HILITE_CONTROL( F( 1 ).K( 1 ).C, BUTTON_OR_BOX );
    VERIFIE( not GET_PIXEL( 9, 13 ), "HILITE_CONTROL DANS L'ETAT OU IL EST DEJA A RETRACE LE CONTROLE" );
    SET_PORT( SAUVE );
    REDESSINE( 1 );
    CONTROLE( "HILITE_CONTROL SANS CHANGEMENT" );
  end TRACE_ET_PORT;

--______________________________________________________________________________________________________________________
--        SCENE 3

  procedure VALEURS_ET_PLACES is
  begin
    SCENE( 3, "LES VALEURS, LES BORNES, LA PLACE ET LA TAILLE" );
    DEBUT;
    OUVRE;
    PREPARE( 2, TRUE );
    CREE( 1, 1, SCROLL_BAR, RC( 4, 4, 100, 20 ), 1, TRUE, 50, 0, 100 );     CONTROLE( "BARRE HORIZONTALE, 50 DE 0 A 100" );
    PREPARE( 2, TRUE );
    CREE( 1, 2, SCROLL_BAR, RC( 110, 4, 126, 66 ), 1, TRUE, 500, 10, 20 );  CONTROLE( "BARRE VERTICALE, 500 DEMANDE DE 10 A 20" );
    PREPARE( 2, TRUE );
    CREE( 1, 3, SCROLL_BAR, RC( 214, 4, 230, 66 ), 1, TRUE, -5, 0, 0 );     CONTROLE( "BARRE VERTICALE, -5 DEMANDE DE 0 A 0" );
    PREPARE( 2, TRUE ); VALEUR( 1, 1, 0 );	    CONTROLE( "SET_CTL_VALUE 0" );
    PREPARE( 2, TRUE ); VALEUR( 1, 1, 100 );	    CONTROLE( "SET_CTL_VALUE 100" );
    PREPARE( 2, TRUE ); VALEUR( 1, 1, 32767 );	    CONTROLE( "SET_CTL_VALUE 32767" );
    PREPARE( 2, TRUE ); VALEUR( 1, 1, -32768 );	    CONTROLE( "SET_CTL_VALUE -32768" );
    PREPARE( 2, TRUE ); VALEUR( 1, 1, 37 );	    CONTROLE( "SET_CTL_VALUE 37" );
    PREPARE( 2, TRUE ); MINIMUM( 1, 1, 50 );	    CONTROLE( "SET_CTL_MIN 50, AU-DESSUS DE LA VALEUR" );
    PREPARE( 2, TRUE ); MINIMUM( 1, 1, 0 );	    CONTROLE( "SET_CTL_MIN 0" );
    PREPARE( 2, TRUE ); VALEUR( 1, 1, 37 );	    CONTROLE( "SET_CTL_VALUE 37, DE NOUVEAU" );
    PREPARE( 2, TRUE ); MAXIMUM( 1, 1, 20 );	    CONTROLE( "SET_CTL_MAX 20, SOUS LA VALEUR" );
    PREPARE( 2, TRUE ); MINIMUM( 1, 1, 30 );	    CONTROLE( "SET_CTL_MIN 30, AU-DESSUS DU MAXIMUM" );
    PREPARE( 2, TRUE ); MAXIMUM( 1, 1, 32767 );	    CONTROLE( "SET_CTL_MAX 32767" );
    PREPARE( 2, TRUE ); MINIMUM( 1, 1, -32768 );	    CONTROLE( "SET_CTL_MIN -32768" );
    PREPARE( 2, TRUE ); VALEUR( 1, 1, 32767 );	    CONTROLE( "SET_CTL_VALUE 32767 DE -32768 A 32767" );
    PREPARE( 2, TRUE ); VALEUR( 1, 1, 0 );	    CONTROLE( "SET_CTL_VALUE 0 DE -32768 A 32767" );
    PREPARE( 2, TRUE ); MAXIMUM( 1, 2, 5 );	    CONTROLE( "SET_CTL_MAX 5, SOUS LE MINIMUM" );
    PREPARE( 2, TRUE ); VALEUR( 1, 3, 7 );	    CONTROLE( "SET_CTL_VALUE DE 0 A 0" );
    PREPARE( 2, TRUE ); DEPLACE( 1, 1, PT( 2, 40 ) ); CONTROLE( "MOVE_CONTROL" );
    PREPARE( 2, TRUE ); RETAILLE( 1, 1, 70, 16 );	    CONTROLE( "SIZE_CONTROL" );
    PREPARE( 2, TRUE ); RETAILLE( 1, 2, 16, 50 );	    CONTROLE( "SIZE_CONTROL BARRE VERTICALE" );
    PREPARE( 2, TRUE ); CACHE( 1, 2 );		    CONTROLE( "HIDE_CONTROL" );
    PREPARE( 2, TRUE ); DEPLACE( 1, 2, PT( 150, 6 ) ); CONTROLE( "MOVE_CONTROL D'UN CONTROLE CACHE" );
    PREPARE( 2, TRUE ); RETAILLE( 1, 2, 16, 60 );	    CONTROLE( "SIZE_CONTROL D'UN CONTROLE CACHE" );
    PREPARE( 2, TRUE ); VALEUR( 1, 2, 3 );	    CONTROLE( "SET_CTL_VALUE D'UN CONTROLE CACHE" );
    PREPARE( 2, TRUE ); MONTRE( 1, 2 );		    CONTROLE( "SHOW_CONTROL" );
    PREPARE( 2, TRUE ); MONTRE( 1, 2 );		    CONTROLE( "SHOW_CONTROL D'UN CONTROLE VISIBLE" );
    PREPARE( 1, TRUE );										--| DRAG_CONTROL, LE BOUTON DE LA SOURIS LEVE :
    DRAG_CONTROL( F( 1 ).K( 1 ).C, PT( 10, 44 ), CADRE, CADRE, NO_CONSTRAINT );					--| LE CONTROLE NE BOUGE PAS
    CONTROLE( "DRAG_CONTROL, LE BOUTON LEVE" );
    PREPARE( 0, FALSE );
    SET_C_REF_CON( F( 1 ).K( 1 ).C, EN_POIGNEE( F( 1 ).K( 2 ).C ) ); F( 1 ).K( 1 ).REF := EN_POIGNEE( F( 1 ).K( 2 ).C );
    SET_CTL_ACTION( F( 1 ).K( 3 ).C, MON_ACTION'ADDRESS );	         F( 1 ).K( 3 ).ACT := MON_ACTION'ADDRESS;
    CONTROLE( "SET_C_REF_CON, SET_CTL_ACTION" );
  end VALEURS_ET_PLACES;

--______________________________________________________________________________________________________________________
--        SCENE 4

  procedure SANS_SOURIS is
    Z			  : CONTROL_PART;
    C			  : CONTROL;
  begin
    SCENE( 4, "TEST_CONTROL, FIND_CONTROL, TRACK_CONTROL (LE BOUTON DE LA SOURIS LEVE)" );
    DEBUT;
    OUVRE;
    PREPARE( 0, FALSE );
    CREE( 1, 1, PUSH_BUTTON, RC( 6, 10, 96, 34 ), 3, TRUE, 0, 0, 1 );
    CREE( 1, 2, SCROLL_BAR, RC( 110, 4, 126, 66 ), 1, TRUE, 5, 0, 10 );
    CREE( 1, 3, CHECK_BOX, RC( 214, 10, 304, 28 ), 3, TRUE, 0, 0, 1 );
    CONTROLE( "TROIS CONTROLES" );

    PREPARE( 2, FALSE );										--| UN BOUTON ACTIF, SANS ACTION
    Z := TRACK_CONTROL( F( 1 ).K( 1 ).C, PT( 20, 20 ) );
    VERIFIE( Z = BUTTON_OR_BOX, "TRACK_CONTROL D'UN BOUTON, LA SOURIS DEJA LEVEE : " & CONTROL_PART'IMAGE( Z ) );
    CONTROLE( "TRACK_CONTROL D'UN BOUTON" );

    PREPARE( 2, FALSE );										--| L'ACTION DONNEE A L'APPEL
    APPELS_ACTION := 0; ACTION_AVANCE := TRUE; ACTION_CHANGE_PORT := TRUE;
    Z := TRACK_CONTROL( F( 1 ).K( 2 ).C, PT( 118, 60 ), MON_ACTION'ADDRESS );
    VERIFIE( Z = DOWN_ARROW, "TRACK_CONTROL SUR LA SECONDE FLECHE : " & CONTROL_PART'IMAGE( Z ) );
    VERIFIE( APPELS_ACTION = 1, "TRACK_CONTROL SUR UNE FLECHE, RELACHEE AUSSITOT : L'ACTION APPELEE" & NATURAL'IMAGE( APPELS_ACTION ) & " FOIS" );
    VERIFIE( APPELS_ACTION = 0 or else ( DERNIER_C = F( 1 ).K( 2 ).C and DERNIERE_P = DOWN_ARROW ),
             "L'ACTION N'A PAS RECU LE CONTROLE ET LA PARTIE" );
    F( 1 ).K( 2 ).VAL := 6;
    CONTROLE( "TRACK_CONTROL AVEC UNE ACTION QUI CHANGE LE PORT COURANT" );

    PREPARE( 1, FALSE );										--| L'ACTION DU CONTROLE
    SET_CTL_ACTION( F( 1 ).K( 2 ).C, MON_ACTION'ADDRESS ); F( 1 ).K( 2 ).ACT := MON_ACTION'ADDRESS;
    APPELS_ACTION := 0; ACTION_CHANGE_PORT := FALSE;
    Z := TRACK_CONTROL( F( 1 ).K( 2 ).C, PT( 118, 8 ) );
    VERIFIE( Z = UP_ARROW and APPELS_ACTION = 1 and DERNIERE_P = UP_ARROW,
             "TRACK_CONTROL SANS ACTION DONNEE : CELLE DU CONTROLE N'EST PAS APPELEE (" & CONTROL_PART'IMAGE( Z ) & ")" );
    F( 1 ).K( 2 ).VAL := 7;
    CONTROLE( "TRACK_CONTROL, L'ACTION DU CONTROLE" );

    PREPARE( 1, FALSE );										--| LE CURSEUR : LE POINTEUR, RANGE PAR LE
    APPELS_ACTION := 0;										--| SCRIPT AU COIN DE L'ECRAN, EST HORS DU
    declare											--| CADRE OU LE TIRAGE VAUT : ABANDON
      T			  : constant RECT		  := CURSEUR( F( 1 ).K( 2 ) );
    begin
      Z := TRACK_CONTROL( F( 1 ).K( 2 ).C, T.TOP_LEFT + PT( 3, 3 ) );
    end;
    VERIFIE( Z = NOTHING, "TRACK_CONTROL SUR LE CURSEUR, LE POINTEUR AU LOIN : " & CONTROL_PART'IMAGE( Z ) );
    VERIFIE( APPELS_ACTION = 0, "TRACK_CONTROL SUR LE CURSEUR A APPELE L'ACTION" );
    VERIFIE( GET_CTL_VALUE( F( 1 ).K( 2 ).C ) = 7, "TRACK_CONTROL SUR LE CURSEUR, ABANDONNE, A CHANGE LA VALEUR" );
    CONTROLE( "TRACK_CONTROL SUR LE CURSEUR" );

    PREPARE( 1, FALSE );										--| HORS DU CONTROLE
    Z := TRACK_CONTROL( F( 1 ).K( 1 ).C, PT( 200, 100 ) );
    VERIFIE( Z = NOTHING, "TRACK_CONTROL D'UN POINT HORS DU CONTROLE : " & CONTROL_PART'IMAGE( Z ) );
    CONTROLE( "TRACK_CONTROL HORS DU CONTROLE" );

    PREPARE( 1, FALSE ); ALLUME( 1, 1, INACTIVE ); CONTROLE( "BOUTON INACTIF" );				--| UN CONTROLE INACTIF (DECISION DU LOT 6O)
    PREPARE( 2, FALSE );
    APPELS_ACTION := 0; ACTION_AVANCE := FALSE;
    Z := TRACK_CONTROL( F( 1 ).K( 1 ).C, PT( 20, 20 ), MON_ACTION'ADDRESS );
    VERIFIE( Z = NOTHING, "TRACK_CONTROL D'UN BOUTON INACTIF REND " & CONTROL_PART'IMAGE( Z ) & " (ATTENDU NOTHING)" );
    VERIFIE( APPELS_ACTION = 0, "TRACK_CONTROL D'UN BOUTON INACTIF A APPELE L'ACTION" );
    VERIFIE( TEST_CONTROL( F( 1 ).K( 1 ).C, PT( 20, 20 ) ) = INACTIVE, "TEST_CONTROL D'UN BOUTON INACTIF NE REND PAS INACTIVE" );
    CONTROLE( "TRACK_CONTROL D'UN BOUTON INACTIF" );
    PREPARE( 2, FALSE ); ALLUME( 1, 2, INACTIVE );
    Z := TRACK_CONTROL( F( 1 ).K( 2 ).C, PT( 118, 60 ), MON_ACTION'ADDRESS );
    VERIFIE( Z = NOTHING and APPELS_ACTION = 0, "TRACK_CONTROL D'UNE BARRE INACTIVE REND " & CONTROL_PART'IMAGE( Z ) );
    CONTROLE( "TRACK_CONTROL D'UNE BARRE INACTIVE" );

    PREPARE( 2, FALSE ); CACHE( 1, 3 );									--| UN CONTROLE CACHE
    Z := TRACK_CONTROL( F( 1 ).K( 3 ).C, PT( 220, 16 ), MON_ACTION'ADDRESS );
    VERIFIE( Z = NOTHING and APPELS_ACTION = 0, "TRACK_CONTROL D'UN CONTROLE CACHE REND " & CONTROL_PART'IMAGE( Z ) );
    CONTROLE( "TRACK_CONTROL D'UN CONTROLE CACHE" );

    PREPARE( 0, FALSE );										--| DES ARGUMENTS NULS
    C := EN_CONTROLE( null );
    Z := TRACK_CONTROL( C, PT( 1, 1 ) );
    VERIFIE( Z = NOTHING, "TRACK_CONTROL D'UN CONTROLE NUL" );
    VERIFIE( TEST_CONTROL( C, PT( 1, 1 ) ) = NOTHING, "TEST_CONTROL D'UN CONTROLE NUL" );
    Z := INACTIVE;
    FIND_CONTROL( PT( 20, 20 ), NO_WINDOW, C, Z );
    VERIFIE( Z = NOTHING and EN_POIGNEE( C ) = null, "FIND_CONTROL( NO_WINDOW )" );
    CONTROLE( "DES ARGUMENTS NULS" );

    PREPARE( 0, FALSE ); ALLUME( 1, 1, NOTHING ); CONTROLE( "BOUTON ACTIF" );					--| LA FENETRE CACHEE : FIND_CONTROL NE TROUVE
    HIDE_WINDOW( F( 1 ).W );										--| RIEN (INSIDE MACINTOSH I-323)
    FIND_CONTROL( PT( 20, 20 ), F( 1 ).W, C, Z );
    VERIFIE( Z = NOTHING and EN_POIGNEE( C ) = null, "FIND_CONTROL DANS UNE FENETRE CACHEE REND " & CONTROL_PART'IMAGE( Z ) );
    SHOW_WINDOW( F( 1 ).W );
    SELECT_WINDOW( F( 2 ).W );
    SET_PORT( GET_W_MGR_PORT );
    SERVIR;
    PREPARE( 0, FALSE ); CONTROLE( "LA FENETRE REMONTREE" );
  exception
    when others =>
      ACTION_CHANGE_PORT := FALSE; ACTION_AVANCE := FALSE;
      raise;
  end SANS_SOURIS;

--______________________________________________________________________________________________________________________
--        SCENE 5

  procedure A_LA_SOURIS is										--| LE SCRIPT AGIT SUR L'ECRAN XVFB A CHAQUE
    E			  : EVENT_RECORD;								--| "ACTION N"
    Z			  : CONTROL_PART;
    P			  : POINT;
    procedure DEMANDE ( N :POSITIVE ) is
    begin
      DIT( "ACTION" & POSITIVE'IMAGE( N ) );
    end DEMANDE;
    procedure ATTENDS ( OU :STRING ) is									--| LE PROCHAIN MOUSE_DOWN (AU PLUS DIX SECONDES)
      FIN			  : constant CALENDAR.TIME	  := CALENDAR."+"( CALENDAR.CLOCK, 10.0 );
      X			  : EVENT_RECORD;
    begin
      loop
        GET_NEXT_EVENT( EVERY_EVENT, X );
        SERT( X );
        if X.WHAT = MOUSE_DOWN then
          E := X;
          SET_PORT( PORT_OF( F( 1 ).W ) );
          P := GLOBAL_TO_LOCAL( E.WHERE );
          SET_PORT( PORT_AVANT );
          return;
        end if;
        if CALENDAR.">"( CALENDAR.CLOCK, FIN ) then
          ECHEC( OU & " : PAS DE MOUSE_DOWN EN DIX SECONDES" );
          E := X; P := PT( -100, -100 );
          return;
        end if;
      end loop;
    end ATTENDS;
    procedure RELACHE is										--| ATTENDRE QUE LE BOUTON SOIT LEVE
      X			  : EVENT_RECORD;
    begin
      for I in 1 .. 100 loop
        exit when not BUTTON;
        GET_NEXT_EVENT( EVERY_EVENT, X );
        delay 0.05;
      end loop;
      FLUSH_EVENTS( EVERY_EVENT, NONE );
    end RELACHE;
  begin
    SCENE( 5, "LE SUIVI A LA SOURIS : TRACK_CONTROL (ACTIONS DU SCRIPT PAR xdotool)" );
    DEBUT;
    OUVRE;
    SET_EVENT_MASK( EVERY_EVENT );
    PREPARE( 0, FALSE );
    CREE( 1, 1, PUSH_BUTTON, RC( 6, 10, 96, 34 ), 3, TRUE, 0, 0, 1 );						--| ECRAN : (26,70) A (116,94)
    CREE( 1, 2, SCROLL_BAR, RC( 110, 4, 126, 204 ), 1, TRUE, 0, 0, 100 );					--| ECRAN : (130,64) A (146,264)
    CREE( 1, 3, PUSH_BUTTON, RC( 214, 10, 304, 34 ), 5, TRUE, 0, 0, 1 );					--| ECRAN : (234,70) A (324,94)
    ALLUME( 1, 3, INACTIVE );
    CONTROLE( "TROIS CONTROLES" );
    SELECT_WINDOW( F( 1 ).W ); SET_PORT( GET_W_MGR_PORT ); SERVIR;
    FLUSH_EVENTS( EVERY_EVENT, NONE );

    PREPARE( 0, FALSE );										--| 1 : ENFONCE ET RELACHE DANS LE BOUTON
    APPELS_ACTION := 0; ACTION_AVANCE := FALSE; ACTION_CHANGE_PORT := FALSE; ALLUME_PENDANT := FALSE;
    SONDE_PENDANT := PT( 7, 11 );
    DEMANDE( 1 );
    ATTENDS( "ACTION 1" );
    Z := TRACK_CONTROL( F( 1 ).K( 1 ).C, P, MON_ACTION'ADDRESS );
    VERIFIE( Z = BUTTON_OR_BOX, "BOUTON ENFONCE ET RELACHE DEDANS : TRACK_CONTROL REND " & CONTROL_PART'IMAGE( Z ) );
    VERIFIE( APPELS_ACTION >= 5, "BOUTON TENU UNE SECONDE : L'ACTION APPELEE" & NATURAL'IMAGE( APPELS_ACTION ) & " FOIS" );
    VERIFIE( ALLUME_PENDANT, "LE BOUTON N'ETAIT PAS ALLUME PENDANT LE SUIVI" );
    RELACHE;
    CONTROLE( "ACTION 1" );

    PREPARE( 2, FALSE );										--| 2 : ENFONCE DEDANS, RELACHE DEHORS
    APPELS_ACTION := 0;
    DEMANDE( 2 );
    ATTENDS( "ACTION 2" );
    Z := TRACK_CONTROL( F( 1 ).K( 1 ).C, P, MON_ACTION'ADDRESS );
    VERIFIE( Z = NOTHING, "BOUTON ENFONCE DEDANS ET RELACHE DEHORS : TRACK_CONTROL REND " & CONTROL_PART'IMAGE( Z ) );
    RELACHE;
    CONTROLE( "ACTION 2" );

    PREPARE( 2, FALSE );										--| 3 : LA SECONDE FLECHE TENUE UNE SECONDE,
    APPELS_ACTION := 0; ACTION_AVANCE := TRUE; ACTION_CHANGE_PORT := TRUE;					--| L'ACTION CHANGE LE PORT COURANT
    DEMANDE( 3 );
    ATTENDS( "ACTION 3" );
    Z := TRACK_CONTROL( F( 1 ).K( 2 ).C, P, MON_ACTION'ADDRESS );
    VERIFIE( Z = DOWN_ARROW, "FLECHE TENUE : TRACK_CONTROL REND " & CONTROL_PART'IMAGE( Z ) );
    VERIFIE( APPELS_ACTION >= 10 and APPELS_ACTION <= 60, "FLECHE TENUE UNE SECONDE : L'ACTION APPELEE" & NATURAL'IMAGE( APPELS_ACTION ) & " FOIS" );
    VERIFIE( DERNIER_C = F( 1 ).K( 2 ).C and DERNIERE_P = DOWN_ARROW, "L'ACTION N'A PAS RECU LA BARRE ET SA FLECHE" );
    F( 1 ).K( 2 ).VAL := SHORT( APPELS_ACTION );
    if F( 1 ).K( 2 ).VAL > 100 then F( 1 ).K( 2 ).VAL := 100; end if;
    ACTION_CHANGE_PORT := FALSE; ACTION_AVANCE := FALSE;
    RELACHE;
    CONTROLE( "ACTION 3" );

    PREPARE( 0, FALSE ); VALEUR( 1, 2, 0 ); CONTROLE( "LA VALEUR A 0" );
    PREPARE( 0, FALSE );										--| 4 : LE CURSEUR TIRE DE 78 PIXELS VERS LE BAS
    DEMANDE( 4 );											--| (COURSE : 200 - 48 + 2 = 154 PIXELS ; 50,6
												--| S'ARRONDIT A 51)
    ATTENDS( "ACTION 4" );
    Z := TRACK_CONTROL( F( 1 ).K( 2 ).C, P );
    VERIFIE( Z = THUMB, "CURSEUR TIRE : TRACK_CONTROL REND " & CONTROL_PART'IMAGE( Z ) );
    VERIFIE( GET_CTL_VALUE( F( 1 ).K( 2 ).C ) = 51, "CURSEUR TIRE DE 78 PIXELS SUR 154 : VALEUR " & IMG( GET_CTL_VALUE( F( 1 ).K( 2 ).C ) )
             & " AU LIEU DE 51" );
    F( 1 ).K( 2 ).VAL := GET_CTL_VALUE( F( 1 ).K( 2 ).C );
    RELACHE;
    CONTROLE( "ACTION 4" );

    PREPARE( 0, FALSE );										--| 5 : LE CURSEUR TIRE LOIN SUR LE COTE :
    DEMANDE( 5 );											--| ABANDON
    ATTENDS( "ACTION 5" );
    Z := TRACK_CONTROL( F( 1 ).K( 2 ).C, P );
    VERIFIE( Z = NOTHING, "CURSEUR TIRE LOIN SUR LE COTE : TRACK_CONTROL REND " & CONTROL_PART'IMAGE( Z ) );
    RELACHE;
    CONTROLE( "ACTION 5" );

    PREPARE( 0, FALSE );										--| 6 : LE BOUTON INACTIF
    APPELS_ACTION := 0;
    DEMANDE( 6 );
    ATTENDS( "ACTION 6" );
    FIND_CONTROL( P, F( 1 ).W, DERNIER_C, Z );
    VERIFIE( DERNIER_C = F( 1 ).K( 3 ).C and Z = INACTIVE, "CLIC SUR LE BOUTON INACTIF : FIND_CONTROL REND " & CONTROL_PART'IMAGE( Z ) );
    Z := TRACK_CONTROL( F( 1 ).K( 3 ).C, P, MON_ACTION'ADDRESS );
    VERIFIE( Z = NOTHING and APPELS_ACTION = 0, "CLIC SUR LE BOUTON INACTIF : TRACK_CONTROL REND " & CONTROL_PART'IMAGE( Z ) );
    RELACHE;
    CONTROLE( "ACTION 6" );
    DEMANDE( 7 );											--| FIN DES ACTIONS : LE POINTEUR RANGE
    delay 1.0;
    FERME;
  end A_LA_SOURIS;

--______________________________________________________________________________________________________________________
--        SCENE 6

  procedure ZONE_SERREE is
    AVANT			  : SYSTEM.ADDRESS;
    H			  : MEMORY.HDL;
    QUOI			  : STRING( 1 .. 40 )	  := ( others => ' ' );
    LQ			  : NATURAL		  := 0;
    NC_COURANT		  : NUM_C			  := 1;
    ARRET			  : BOOLEAN		  := FALSE;
    function  OU return STRING is
    begin
      return QUOI( 1 .. LQ ) & " " & NOM( 1, NC_COURANT );
    end OU;
    procedure SERRE ( NC :NUM_C; S :STRING ) is								--| AVANT UNE OPERATION SUR F1.NC
    begin
      LQ := S'LENGTH; QUOI( 1 .. LQ ) := S; NC_COURANT := NC;
      PREPARE( 0, FALSE );
      H := EN_POIGNEE( F( 1 ).K( NC ).C );
      ARME( H );
      AVANT := H.all;
    end SERRE;
    function  PAS return BOOLEAN is									--| APRES ELLE
    begin
      if H /= null and then F( 1 ).K( NC_COURANT ).LA and then SYSTEM."/="( H.all, AVANT ) then DEPLACEMENTS := DEPLACEMENTS + 1; end if;
      DESARME;
      return CONTROLE( OU & " (LA FICHE DEPLACEE PAR L'OPERATION)" );
    end PAS;
  begin
    SCENE( 6, "LA ZONE SERREE : LA FICHE DU CONTROLE EST DEPLACEE PAR LA PREMIERE ALLOCATION DE CHAQUE OPERATION" );
    DEBUT;
    OUVRE;
    DEPLACEMENTS := 0; ARMEMENTS := 0;
    PREPARE( 0, FALSE );
    CREE( 1, 1, SCROLL_BAR, RC( 4, 4, 100, 20 ), 2, TRUE, 5, 0, 10 );						--| LES BARRES ONT ICI UN TITRE (QU'ELLES NE
    CREE( 1, 2, PUSH_BUTTON, RC( 110, 10, 200, 34 ), 3, TRUE, 0, 0, 1 );					--| TRACENT PAS) : SUR LE LOT 6N, UN TITRE VIDE
    CREE( 1, 3, CHECK_BOX, RC( 214, 10, 304, 28 ), 3, TRUE, 1, 0, 1 );					--| ARRETAIT LA SCENE AVANT LA ZONE SERREE
    CREE( 1, 4, SCROLL_BAR, RC( 10, 76, 26, 136 ), 2, TRUE, 2, 0, 4 );
    CONTROLE( "QUATRE CONTROLES" );
    for TOUR in 1 .. 3 loop
      for NC in 1 .. 4 loop
        begin
          SERRE( NC, "HIDE_CONTROL" );		CACHE( 1, NC );				exit when not PAS;
          SERRE( NC, "MOVE_CONTROL (CACHE)" );	DEPLACE( 1, NC, F( 1 ).K( NC ).B.TOP_LEFT + PT( 1, 1 ) ); exit when not PAS;
          SERRE( NC, "SHOW_CONTROL" );		MONTRE( 1, NC );				exit when not PAS;
          SERRE( NC, "MOVE_CONTROL" );		DEPLACE( 1, NC, F( 1 ).K( NC ).B.TOP_LEFT - PT( 1, 1 ) ); exit when not PAS;
          SERRE( NC, "SIZE_CONTROL" );
          if VERTICALE( F( 1 ).K( NC ) ) then RETAILLE( 1, NC, F( 1 ).K( NC ).B.BOT_RIGHT.H - F( 1 ).K( NC ).B.TOP_LEFT.H, 58 + SHORT( TOUR ) );
          else RETAILLE( 1, NC, 86 + SHORT( TOUR ), F( 1 ).K( NC ).B.BOT_RIGHT.V - F( 1 ).K( NC ).B.TOP_LEFT.V );
          end if;
          exit when not PAS;
          SERRE( NC, "HILITE_CONTROL INACTIVE" ); ALLUME( 1, NC, INACTIVE );			exit when not PAS;
          SERRE( NC, "HILITE_CONTROL NOTHING" );	ALLUME( 1, NC, NOTHING );			exit when not PAS;
          SERRE( NC, "SET_CTL_VALUE" );		VALEUR( 1, NC, SHORT( TOUR mod 2 ) );		exit when not PAS;
          SERRE( NC, "SET_CTL_MAX" );		MAXIMUM( 1, NC, SHORT( 3 + TOUR ) );		exit when not PAS;
          SERRE( NC, "SET_C_TITLE" );		INTITULE( 1, NC, 4 + ( TOUR mod 3 ) );		exit when not PAS;
          SERRE( NC, "TRACK_CONTROL" );
          declare
            Z		  : CONTROL_PART;
          begin
            Z := TRACK_CONTROL( F( 1 ).K( NC ).C, F( 1 ).K( NC ).B.TOP_LEFT + PT( 3, 3 ) );
          end;
          exit when not PAS;
          SERRE( NC, "DRAW_CONTROLS" );		DRAW_CONTROLS( F( 1 ).W );			exit when not PAS;
        exception
          when others =>
            DESARME;
            ECHEC( OU & " : EXCEPTION, LA FICHE DEPLACEE PAR L'OPERATION" );
            ARRET := TRUE;
            exit;
        end;
      end loop;
      exit when ARRET;
    end loop;
    if not ARRET then
      begin
        SERRE( 2, "NEW_CONTROL, AUPRES DE" );								--| LA FICHE DE C2 BOUGE PENDANT QU'ON CREE C5
        CREE( 1, 5, RADIO_BUTTON, RC( 110, 80, 200, 96 ), 5, TRUE, 1, 0, 1 );
        ARRET := not PAS;
        SERRE( 4, "DISPOSE_CONTROL DE C2, AUPRES DE" ); DETRUIT( 1, 2 );
        ARRET := not PAS;
        SERRE( 4, "KILL_CONTROLS, DONT" );
        for NC in NUM_C loop
          F( 1 ).K( NC ).LA := FALSE;
        end loop;
        KILL_CONTROLS( F( 1 ).W );
        H := null;
        ARRET := not PAS;
      exception
        when others =>
          DESARME;
          ECHEC( OU & " : EXCEPTION, UNE FICHE DEPLACEE PAR L'OPERATION" );
      end;
    end if;
    DIT( "  (" & IMG( ARMEMENTS ) & " OPERATIONS EN ZONE SERREE," & NATURAL'IMAGE( DEPLACEMENTS ) & " FICHES DEPLACEES)" );
    VERIFIE( DEPLACEMENTS * 2 >= ARMEMENTS or ECHECS_SCENE > 0,
             "LE BANC : LA SCENE N'A DEPLACE QUE" & NATURAL'IMAGE( DEPLACEMENTS ) & " FICHES EN" & NATURAL'IMAGE( ARMEMENTS ) & " OPERATIONS" );
    DESARME;
  exception
    when others =>
      DESARME;
      raise;
  end ZONE_SERREE;

--______________________________________________________________________________________________________________________
--        SCENE 7

  procedure HASARDS is
    NF			  : NUM_F;
    NC			  : NUM_C;
    function  CADRE_AU_HASARD ( NC :NUM_C; G :VARIANT ) return RECT is					--| DANS LA CASE, A DEUX PIXELS DES BORDS
      CS			  : constant RECT		  := CASE_DE( NC );
      L, H		  : SHORT;
      P			  : POINT;
    begin
      case G is
        when PUSH_BUTTON  => L := ENTRE( 44, 96 ); H := ENTRE( 18, 40 );
        when CHECK_BOX | RADIO_BUTTON => L := ENTRE( 30, 96 ); H := ENTRE( 14, 26 );
        when SCROLL_BAR =>
          if HASARD( 2 ) = 0 then L := 16; H := ENTRE( 50, 64 );
          else L := ENTRE( 50, 98 ); H := 16;
          end if;
      end case;
      P := CS.TOP_LEFT + ( H => ENTRE( 2, LCASE - 2 - INTEGER( L ) ), V => ENTRE( 2, HCASE - 2 - INTEGER( H ) ) );
      return ( P, P + ( H => L, V => H ) );
    end CADRE_AU_HASARD;
    function  PARTIE_AU_HASARD ( G :VARIANT ) return CONTROL_PART is
    begin
      if G = SCROLL_BAR then
        case HASARD( 7 ) is
          when 0	  => return INACTIVE;
          when 1	  => return UP_ARROW;
          when 2	  => return DOWN_ARROW;
          when 3	  => return PAGE_UP;
          when 4	  => return PAGE_DOWN;
          when others => return NOTHING;
        end case;
      end if;
      case HASARD( 4 ) is
        when 0	=> return INACTIVE;
        when 1	=> return BUTTON_OR_BOX;
        when others => return NOTHING;
      end case;
    end PARTIE_AU_HASARD;
    function  VALEUR_AU_HASARD return SHORT is
    begin
      case HASARD( 6 ) is
        when 0	=> return 0;
        when 1	=> return 1;
        when 2	=> return ENTRE( -32768, 32767 );
        when others => return ENTRE( -5, 30 );
      end case;
    end VALEUR_AU_HASARD;
  begin
    SCENE( 7, "AU HASARD :" & INTEGER'IMAGE( NB_OPS ) & " OPERATIONS CONTRE LE MODELE (ARRET AU PREMIER ECART)" );
    DEBUT;
    OUVRE;
    DEPLACEMENTS := 0; ARMEMENTS := 0;
    for N in 1 .. NB_OPS loop
      declare
        OP		  : constant NATURAL	  := HASARD( 16 );
        DIT_OP		  : STRING( 1 .. 90 )	  := ( others => ' ' );
        L			  : NATURAL		  := 0;
        SERRE		  : constant BOOLEAN	  := GRAINE mod 2 = 0 and HASARD( 3 ) = 0;
        AVANT		  : SYSTEM.ADDRESS;
        H			  : MEMORY.HDL		  := null;
        procedure NOTE ( S :STRING ) is
        begin
          L := S'LENGTH; DIT_OP( 1 .. L ) := S;
        end NOTE;
        procedure ARMER is										--| JUSTE AVANT L'APPEL
        begin
          if SERRE and F( NF ).K( NC ).LA then
            H := EN_POIGNEE( F( NF ).K( NC ).C );
            ARME( H );
            AVANT := H.all;
          end if;
        end ARMER;
      begin
        NF := 1 + HASARD( NBF ); NC := 1 + HASARD( NBC );
        PREPARE( HASARD( NBF + 1 ), HASARD( 2 ) = 0 );
        if not F( NF ).K( NC ).LA then
          declare
            G		  : constant VARIANT	  := VARIANT'VAL( HASARD( 4 ) );
            B		  : constant RECT		  := CADRE_AU_HASARD( NC, G );
            VU		  : constant BOOLEAN	  := HASARD( 5 ) /= 0;
            A, M		  : SHORT;
          begin
            A := VALEUR_AU_HASARD; M := VALEUR_AU_HASARD;
            if G /= SCROLL_BAR then A := 0; M := 1; end if;
            if M < A then M := A; end if;
            NOTE( "NEW_CONTROL " & NOM( NF, NC ) & " " & VARIANT'IMAGE( G ) & " " & IMG( B ) & " VISIBLE " & BOOLEAN'IMAGE( VU ) );
            CREE( NF, NC, G, B, 1 + HASARD( NB_TITRES ), VU, VALEUR_AU_HASARD, A, M );
          end;
        elsif OP = 0 then
          NOTE( "DISPOSE_CONTROL " & NOM( NF, NC ) ); ARMER; DETRUIT( NF, NC );
        elsif OP = 1 then
          NOTE( "HIDE_CONTROL " & NOM( NF, NC ) ); ARMER; CACHE( NF, NC );
        elsif OP = 2 or OP = 3 then
          NOTE( "SHOW_CONTROL " & NOM( NF, NC ) ); ARMER; MONTRE( NF, NC );
        elsif OP = 4 or OP = 5 then
          declare
            Z		  : constant CONTROL_PART	  := PARTIE_AU_HASARD( F( NF ).K( NC ).GENRE );
          begin
            NOTE( "HILITE_CONTROL " & NOM( NF, NC ) & " " & CONTROL_PART'IMAGE( Z ) ); ARMER; ALLUME( NF, NC, Z );
          end;
        elsif OP = 6 or OP = 7 then
          declare
            V		  : constant SHORT		  := VALEUR_AU_HASARD;
          begin
            NOTE( "SET_CTL_VALUE " & NOM( NF, NC ) & " " & IMG( V ) ); ARMER; VALEUR( NF, NC, V );
          end;
        elsif OP = 8 then
          declare
            V		  : constant SHORT		  := VALEUR_AU_HASARD;
          begin
            NOTE( "SET_CTL_MIN " & NOM( NF, NC ) & " " & IMG( V ) ); ARMER; MINIMUM( NF, NC, V );
          end;
        elsif OP = 9 then
          declare
            V		  : constant SHORT		  := VALEUR_AU_HASARD;
          begin
            NOTE( "SET_CTL_MAX " & NOM( NF, NC ) & " " & IMG( V ) ); ARMER; MAXIMUM( NF, NC, V );
          end;
        elsif OP = 10 then
          declare
            T		  : constant NUM_TITRE	  := 1 + HASARD( NB_TITRES );
          begin
            NOTE( "SET_C_TITLE " & NOM( NF, NC ) & " """ & TITRE( T ) & """" ); ARMER; INTITULE( NF, NC, T );
          end;
        elsif OP = 11 then
          declare
            B		  : constant RECT		  := CADRE_AU_HASARD( NC, F( NF ).K( NC ).GENRE );
            T		  : constant POINT		  := F( NF ).K( NC ).B.BOT_RIGHT - F( NF ).K( NC ).B.TOP_LEFT;
            P		  : POINT			  := B.TOP_LEFT;
            CS		  : constant RECT		  := CASE_DE( NC );
          begin
            if P.H + T.H > CS.BOT_RIGHT.H - 2 then P.H := CS.BOT_RIGHT.H - 2 - T.H; end if;
            if P.V + T.V > CS.BOT_RIGHT.V - 2 then P.V := CS.BOT_RIGHT.V - 2 - T.V; end if;
            NOTE( "MOVE_CONTROL " & NOM( NF, NC ) & " EN " & IMG( P ) ); ARMER; DEPLACE( NF, NC, P );
          end;
        elsif OP = 12 then
          declare
            B		  : constant RECT		  := CADRE_AU_HASARD( NC, F( NF ).K( NC ).GENRE );
            T		  : POINT			  := B.BOT_RIGHT - B.TOP_LEFT;
            O		  : constant POINT		  := F( NF ).K( NC ).B.TOP_LEFT;
            CS		  : constant RECT		  := CASE_DE( NC );
          begin
            if F( NF ).K( NC ).GENRE = SCROLL_BAR and then VERTICALE( F( NF ).K( NC ) ) /= ( T.V > T.H ) then
              T := F( NF ).K( NC ).B.BOT_RIGHT - O;							--| UNE BARRE GARDE SON SENS
            end if;
            if O.H + T.H > CS.BOT_RIGHT.H - 2 then T.H := CS.BOT_RIGHT.H - 2 - O.H; end if;
            if O.V + T.V > CS.BOT_RIGHT.V - 2 then T.V := CS.BOT_RIGHT.V - 2 - O.V; end if;
            if F( NF ).K( NC ).GENRE = SCROLL_BAR and then ( ( T.V > T.H and T.V < 50 ) or ( T.V <= T.H and T.H < 50 ) ) then
              T := F( NF ).K( NC ).B.BOT_RIGHT - O;							--| ET LA PLACE DE SON CURSEUR
            end if;
            NOTE( "SIZE_CONTROL " & NOM( NF, NC ) & " " & IMG( T ) ); ARMER; RETAILLE( NF, NC, T.H, T.V );
          end;
        elsif OP = 13 then
          NOTE( "DRAW_CONTROLS F" & IMG( NF ) ); ARMER; DRAW_CONTROLS( F( NF ).W );
        elsif OP = 14 then
          declare
            X		  : FICHE			  renames F( NF ).K( NC );
            P		  : constant POINT		  := X.B.TOP_LEFT + ( H => ENTRE( 0, INTEGER( X.B.BOT_RIGHT.H - X.B.TOP_LEFT.H ) - 1 ),
                                                                                  V => ENTRE( 0, INTEGER( X.B.BOT_RIGHT.V - X.B.TOP_LEFT.V ) - 1 ) );
            ZA		  : CONTROL_PART		  := PARTIE( X, P );
            Z		  : CONTROL_PART;
            AVEC		  : constant BOOLEAN	  := HASARD( 2 ) = 0;
            ATTENDUS	  : NATURAL		  := 0;
          begin
            if ZA = INACTIVE or not X.VU then ZA := NOTHING; end if;
            if ZA = THUMB then ZA := NOTHING; end if;							--| LE POINTEUR EST AU LOIN : TIRAGE ABANDONNE
            if ( AVEC or SYSTEM."/="( X.ACT, SYSTEM.NULL_ADDRESS ) ) and ZA /= NOTHING then ATTENDUS := 1; end if;
            NOTE( "TRACK_CONTROL " & NOM( NF, NC ) & " EN " & IMG( P ) & " " & CONTROL_PART'IMAGE( ZA ) );
            APPELS_ACTION := 0; ACTION_AVANCE := FALSE; ACTION_CHANGE_PORT := HASARD( 2 ) = 0;
            ARMER;
            if AVEC then Z := TRACK_CONTROL( X.C, P, MON_ACTION'ADDRESS ); else Z := TRACK_CONTROL( X.C, P ); end if;
            ACTION_CHANGE_PORT := FALSE;
            if Z /= ZA then
              ECHEC( "OPERATION" & INTEGER'IMAGE( N ) & " (" & DIT_OP( 1 .. L ) & ") : TRACK_CONTROL REND " & CONTROL_PART'IMAGE( Z ) );
              exit;
            end if;
            if APPELS_ACTION /= ATTENDUS then
              ECHEC( "OPERATION" & INTEGER'IMAGE( N ) & " (" & DIT_OP( 1 .. L ) & ") : L'ACTION APPELEE" & NATURAL'IMAGE( APPELS_ACTION ) & " FOIS" );
              exit;
            end if;
            if ZA /= NOTHING then X.ALLUME := NOTHING; end if;						--| LE SUIVI ETEINT LA PARTIE A LA FIN
          end;
        else
          declare
            A		  : constant SYSTEM.ADDRESS	  := MON_ACTION'ADDRESS;
          begin
            NOTE( "SET_C_REF_CON, SET_CTL_ACTION " & NOM( NF, NC ) );
            ARMER;
            SET_C_REF_CON( F( NF ).K( NC ).C, EN_POIGNEE( F( NF ).K( NC ).C ) ); F( NF ).K( NC ).REF := EN_POIGNEE( F( NF ).K( NC ).C );
            if HASARD( 2 ) = 0 then SET_CTL_ACTION( F( NF ).K( NC ).C, A ); F( NF ).K( NC ).ACT := A;
            else SET_CTL_ACTION( F( NF ).K( NC ).C, SYSTEM.NULL_ADDRESS ); F( NF ).K( NC ).ACT := SYSTEM.NULL_ADDRESS;
            end if;
            F( NF ).K( NC ).ACT := GET_CTL_ACTION( F( NF ).K( NC ).C );
            if SYSTEM."/="( F( NF ).K( NC ).ACT, A ) and SYSTEM."/="( F( NF ).K( NC ).ACT, SYSTEM.NULL_ADDRESS ) then
              ECHEC( "OPERATION" & INTEGER'IMAGE( N ) & " : GET_CTL_ACTION" );
              exit;
            end if;
          end;
        end if;
        if H /= null then
          if F( NF ).K( NC ).LA and then SYSTEM."/="( H.all, AVANT ) then DEPLACEMENTS := DEPLACEMENTS + 1; end if;
        end if;
        DESARME;
        exit when not CONTROLE( "OPERATION" & INTEGER'IMAGE( N ) & " (" & DIT_OP( 1 .. L ) & ")" );
      exception
        when others =>
          DESARME;
          ACTION_CHANGE_PORT := FALSE;
          ECHEC( "OPERATION" & INTEGER'IMAGE( N ) & " (" & DIT_OP( 1 .. L ) & ") : EXCEPTION" );
          exit;
      end;
    end loop;
    if GRAINE mod 2 = 0 then
      DIT( "  (" & IMG( ARMEMENTS ) & " OPERATIONS EN ZONE SERREE," & NATURAL'IMAGE( DEPLACEMENTS ) & " FICHES DEPLACEES)" );
    end if;
    begin
      FERME;
    exception
      when others => ECHEC( "EN DETRUISANT LES FENETRES A LA FIN : EXCEPTION" );
    end;
  end HASARDS;

--______________________________________________________________________________________________________________________
--        SCENE 8 (JOUEE SEULE, PAR tools/planche6o.sh : ELLE NE CONTROLE RIEN)

  procedure PLANCHE is										--| UNE FENETRE ET DES CONTROLES DE CHAQUE SORTE,
    W			  : WINDOW;								--| A CAPTURER QUAND LE BANC ECRIT "PRET"
    C			  : CONTROL;
    procedure UN ( G :VARIANT; R :RECT; T :STRING; VAL :SHORT; Z :CONTROL_PART ) is
    begin
      C := NEW_CONTROL( W, R, T, G, TRUE, VAL, 0, 10 );
      if Z /= NOTHING then HILITE_CONTROL( C, Z ); end if;
    exception
      when others => DIT( "  (EXCEPTION POUR " & VARIANT'IMAGE( G ) & " " & T & ")" );
    end UN;
  begin
    SCENE( 8, "LA PLANCHE : DES CONTROLES DE CHAQUE SORTE" );
    DEBUT;
    W := NEW_WINDOW( ( PT( 40, 60 ), PT( 40 + 560, 60 + 250 ) ), "Controles", TRUE, DOCUMENT_NO_GROW, NO_WINDOW, TRUE, null );
    SERVIR;
    SET_PORT( PORT_OF( W ) );
    UN( PUSH_BUTTON,  RC( 10, 10, 100, 34 ),   "Bouton",	       0, NOTHING );				--| LE PORT TEL QUE NEW_WINDOW LE DONNE
    UN( PUSH_BUTTON,  RC( 110, 10, 200, 34 ),  "En exergue",       0, BUTTON_OR_BOX );
    UN( PUSH_BUTTON,  RC( 210, 10, 300, 34 ),  "Inactif",	       0, INACTIVE );
    UN( CHECK_BOX,	  RC( 10, 50, 100, 66 ),   "Case",	       0, NOTHING );
    UN( CHECK_BOX,	  RC( 110, 50, 200, 66 ),  "Cochee",	       1, NOTHING );
    UN( CHECK_BOX,	  RC( 210, 50, 310, 66 ),  "En exergue",       1, BUTTON_OR_BOX );
    UN( CHECK_BOX,	  RC( 320, 50, 440, 66 ),  "Inactive",	       1, INACTIVE );
    UN( RADIO_BUTTON, RC( 10, 80, 100, 96 ),   "Rond",	       0, NOTHING );
    UN( RADIO_BUTTON, RC( 110, 80, 200, 96 ),  "Marque",	       1, NOTHING );
    UN( RADIO_BUTTON, RC( 210, 80, 310, 96 ),  "En exergue",       1, BUTTON_OR_BOX );
    UN( RADIO_BUTTON, RC( 320, 80, 440, 96 ),  "Inactif",	       1, INACTIVE );
    UN( SCROLL_BAR,	  RC( 460, 10, 476, 110 ), "Barre",	       3, NOTHING );
    UN( SCROLL_BAR,	  RC( 490, 10, 506, 110 ), "Barre",	       3, DOWN_ARROW );
    UN( SCROLL_BAR,	  RC( 520, 10, 536, 110 ), "Barre",	       3, INACTIVE );
    PEN_SIZE( 3, 3 ); PEN_PAT( PAT_GRAY );								--| PUIS AVEC LE STYLO ET LA POLICE QU'UNE
    TEXT_FONT( 3 ); TEXT_FACE( ( BOLD => TRUE, others => FALSE ) );						--| APPLICATION PEUT AVOIR LAISSES AU PORT
    UN( PUSH_BUTTON,  RC( 10, 130, 130, 154 ), "Enregistrer",      0, NOTHING );
    UN( CHECK_BOX,	  RC( 140, 130, 260, 146 ), "Cochee",	       1, NOTHING );
    UN( SCROLL_BAR,	  RC( 280, 130, 440, 146 ), "Barre",	       5, NOTHING );
    UN( SCROLL_BAR,	  RC( 460, 130, 476, 230 ), "Barre",	       7, NOTHING );
    PEN_NORMAL;
    MOVE_TO( PT( 10, 190 ) ); DRAW_STRING( "Le texte de l'application, en Geneva gras" );
    DIT( "PRET" );
    delay 6.0;
    DISPOSE_WINDOW( W );
    SET_PORT( GET_W_MGR_PORT );
    SERVIR;
  end PLANCHE;

--______________________________________________________________________________________________________________________

  procedure BUREAU is
  begin
    MOI := CUR_TSK;											--| LE BANC EST LE BUREAU
    GLOBALES.FINDER_TSK      := MOI;
    GLOBALES.INTERACTIVE_TSK := MOI;
    GLOBALES.INTERACTABLES   := NO_TSK;
    SET_GADR( MOI, MES_GLOBALES'ADDRESS );
    MENUS.SET_MENU_BAR( MENUS.NO_MBAR );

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
    SET_PORT( GET_W_MGR_PORT );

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
      P			  : TEXT_IO.FILE_TYPE;
      package ENTIERS	  is new TEXT_IO.INTEGER_IO( INTEGER );
    begin
      TEXT_IO.OPEN( P, TEXT_IO.IN_FILE, "ESSAI_CONTROLES.PARAM" );
      ENTIERS.GET( P, GRAINE ); ENTIERS.GET( P, NB_OPS ); ENTIERS.GET( P, SEULE );
      TEXT_IO.CLOSE( P );
    exception
      when others => null;
    end;
    GERME := LONG( GRAINE );

    for I in RESERVES'RANGE loop									--| LES RESERVES D'ABORD : ELLES RESTENT SOUS
      RESERVES( I ) := NEW_HANDLE( 0 );									--| LES BLOCS ALLOUES ENSUITE
    end loop;
    NB_RESERVES := RESERVES'LAST;
    SET_GROW_ZONE( GAGNE_DE_LA_PLACE'ADDRESS );
    CALIBRE;
    for T in NUM_TITRE loop										--| LES LARGEURS DES TITRES EN POLICE DU SYSTEME
      TEXT_FONT( 0 ); TEXT_SIZE( 0 ); TEXT_FACE( ( others => FALSE ) );
      LARGEURS( T ) := STRING_WIDTH( TITRE( T ) );
    end loop;
    for NF in NUM_F loop
      F( NF ).W := NO_WINDOW; F( NF ).DECOUPE := null;
    end loop;

    if SEULE = 0 or SEULE = 1 then begin LISTE_ET_MEMOIRE;	exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 0 or SEULE = 2 then begin TRACE_ET_PORT;	exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 0 or SEULE = 3 then begin VALEURS_ET_PLACES; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 0 or SEULE = 4 then begin SANS_SOURIS;	exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 0 or SEULE = 5 then
      begin A_LA_SOURIS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); DIT( "ACTION 7" ); end;
    end if;
    if SEULE = 0 or SEULE = 6 then begin ZONE_SERREE;	exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 0 or SEULE = 7 then begin HASARDS;		exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 8 then begin PLANCHE;			exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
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
    use SYSTEM;
    STK_SIZE		  : constant SBYTES		  := 128 * 1024;
    HEAP_SIZE		  : constant SBYTES		  := 1024 * 1024 - STK_SIZE;
    function TO_ADDRESS	  is new UNCHECKED_CONVERSION( ZONE, ADDRESS );
  begin
    MES_GLOBALES.MEM_SIZE := 1024 * 1024;
    MES_GLOBALES.STK_SIZE := STK_SIZE;
    NEW_ZONE( HEAP_SIZE, STK_SIZE );
    NOYAU.GO( "Finder", HEAP_SIZE, STK_SIZE, OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( MES_GLOBALES.MEM_SIZE ) ),
              BUREAU'ADDRESS );
  end GO;

end	BANC_CONTROLES;
