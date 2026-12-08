--        BANC_FENETRES                 BANC DE WINDOWS (LOT 6N), SANS BUREAU (PROGRAMME PRINCIPAL : ESSAI_FENETRES)
--
--        LANCE PAR scripts/essai_fenetres.sh, UNE GRAINE PAR EXECUTION. L'ENTREE STANDARD DONNE "I FA" ; LE FICHIER
--        ESSAI_FENETRES.PARAM DU REPERTOIRE COURANT DONNE LA GRAINE ET LE NOMBRE D'OPERATIONS DE LA SCENE AU HASARD.
--
--        LE BANC TIENT LA PLACE DU BUREAU (COMME BANC_EVENEMENTS) : IL EST LA TACHE DU BUREAU ET LE PROGRAMME AU PREMIER
--        PLAN ; TOUTES LES FENETRES SONT A LUI. IL TIENT UN MODELE DES FENETRES (L'ORDRE, DE DEVANT A DERRIERE, LES
--        FENETRES CACHEES COMPRISES ; LA PLACE ET LA TAILLE DU CONTENU ; LA VISIBILITE) ET, APRES CHAQUE OPERATION, IL SERT
--        LES MISES A JOUR (LE CONTENU EST PEINT EN NOIR) PUIS COMPARE LE SYSTEME AU MODELE (CONTROLE) :
--          - LES EVENEMENTS D'ACTIVATION : LA DESACTIVATION DE L'ANCIENNE FENETRE ACTIVE (SI ELLE EST ENCORE DANS LA
--            LISTE), PUIS L'ACTIVATION DE LA NOUVELLE, ET RIEN D'AUTRE ; LA FENETRE ACTIVE EST LA PREMIERE VISIBLE ;
--          - SEULE LA FENETRE ACTIVE EST ALLUMEE (HILITED) ; FRONT_WINDOW LA REND ;
--          - LA LISTE (NEXT_OF), DEPUIS LA PREMIERE FENETRE DU MODELE : TOUTES LES FENETRES, DANS L'ORDRE, PUIS RIEN ;
--          - LA REGION VISIBLE DE CHAQUE FENETRE : SON CONTENU MOINS LA STRUCTURE DES FENETRES VISIBLES DE DEVANT ;
--          - FIND_WINDOW EN DES POINTS DU CONTENU ET DE LA BARRE DE TITRE, ET AU HASARD ;
--          - L'ECRAN : LE CONTENU NOIR LA OU LA FENETRE EST DEVANT, LA BARRE DE TITRE BLANCHE AU-DESSUS DES RAYURES, LES
--            RAYURES SEULEMENT SUR LA FENETRE ACTIVE, LE GRIS DU BUREAU AILLEURS.
--
--        LES REGLES ATTENDUES SONT CELLES DU LOT 6N (INSIDE MACINTOSH I-267, "THE WINDOW MANAGER", ET LES DECISIONS DE
--        VINCENT) : UNE FENETRE CACHEE EST IGNOREE PARTOUT (FRONT_WINDOW REND LA PREMIERE FENETRE VISIBLE) ; SEND_BEHIND
--        ( W, NO_WINDOW ) ENVOIE W AU FOND ; BRING_TO_FRONT NE CHANGE QUE L'ORDRE (NI ALLUMAGE NI ACTIVATION) ; CACHER LA
--        FENETRE ACTIVE AMENE DEVANT LA PREMIERE VISIBLE DE DERRIERE ; CLOSE_WINDOW RETIRE LA FENETRE SANS RENDRE SA
--        FICHE ; ROUND_CORNER DONNE UNE FENETRE A COINS RONDS.
--
--        SORTIE : "SCENE N TITRE", DES LIGNES "  ECHEC ..." (LES DIX PREMIERES PAR SCENE), "  N ECHEC(S)" PAR SCENE EN
--        ECHEC, LES LIGNES "ACTION N" POUR LE SCRIPT, PUIS "BILAN N ECHEC(S)".

with TEXT_IO, SYSTEM, UNCHECKED_CONVERSION, CALENDAR;
with ASM_CODE, TYPES, MEMORY, KALINDA, GLOBALES;
use  TYPES, KALINDA;

          package body	BANC_FENETRES	is

  use MEMORY, NOYAU, EVENTS, DRAW, WINDOWS;

  MOI			  : TSK;
  MES_GLOBALES		  : GLOBALES.PROG_TASK_GLOBS;
  ECHECS, ECHECS_SCENE	  : NATURAL		  := 0;
  GRAINE, NB_OPS		  : INTEGER		  := 1;
  SEULE			  : INTEGER		  := 0;						--| UNE SCENE SEULEMENT (0 : TOUTES)
  GERME			  : LONG			  := 1;

  function  EN_FENETRE	  is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOWS.WINDOW );
  function  EN_POIGNEE	  is new UNCHECKED_CONVERSION( WINDOWS.WINDOW, MEMORY.HDL );

  MAXF			  : constant		  := 8;
  type FICHE		  is record
                                  W			  : WINDOW;
                                  VUE			  : BOOLEAN;
                                  HG			  : POINT;					--| COIN HAUT GAUCHE GLOBAL DU CONTENU
                                  TAILLE		  : POINT;					--| LARGEUR (H) ET HAUTEUR (V) DU CONTENU
                                end record;
  FICHES			  : array ( 1 .. MAXF ) of FICHE;
  ORDRE			  : array ( 1 .. MAXF ) of NATURAL;						--| LES FICHES DE LA LISTE, DE DEVANT A DERRIERE
  NB			  : NATURAL		  := 0;
  ALLUMEE			  : NATURAL		  := 0;						--| LA FICHE ALLUMEE ET ACTIVE (LE MODELE)
  ACTIVE			  : NATURAL		  := 0;						--| ALLUMEE AU CONTROLE PRECEDENT
  FERMEES			  : array ( 1 .. 64 ) of WINDOW;						--| LES FENETRES FERMEES (CLOSE_WINDOW), RENDUES
  NB_FERMEES		  : NATURAL		  := 0;						--| A LA FIN DE LA SCENE

  ECRAN			  : constant RECT		  := ( ( V => 22, H => 0 ), ( V => 768, H => 1024 ) );

  type ACTIVATION_RECUE	  is record
                                  W			  : WINDOW;
                                  ACTIVE		  : BOOLEAN;
                                end record;
  RECUES			  : array ( 1 .. 8 ) of ACTIVATION_RECUE;
  NB_RECUES		  : NATURAL		  := 0;
  MAJ_RECUES		  : NATURAL		  := 0;
  DERNIERE_MAJ		  : WINDOW;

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

  function  IMG ( P :POINT ) return STRING is
  begin
    return "(" & IMG( P.H ) & "," & IMG( P.V ) & ")";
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

  function  NOM ( I :NATURAL ) return STRING is
  begin
    if I = 0 then return "AUCUNE"; end if;
    return "F" & IMG( LONG( I ) );
  end NOM;

  function  PT ( H, V :INTEGER ) return POINT is
  begin
    return ( V => SHORT( V ), H => SHORT( H ) );
  end PT;

  function  DANS ( P :POINT; R :RECT ) return BOOLEAN is							--| BORDS DROIT ET BAS EXCLUS
  begin
    return P.H >= R.TOP_LEFT.H and P.H < R.BOT_RIGHT.H and P.V >= R.TOP_LEFT.V and P.V < R.BOT_RIGHT.V;
  end DANS;

--______________________________________________________________________________________________________________________
--        LE MODELE (FENETRES DOCUMENT SANS CASE DE RETAILLE)

  function  CONTENU ( I :POSITIVE ) return RECT is
  begin
    return ( FICHES( I ).HG, FICHES( I ).HG + FICHES( I ).TAILLE );
  end CONTENU;

  function  STRUCTURE ( I :POSITIVE ) return RECT is							--| CADRE, BARRE DE TITRE ET OMBRE
  begin
    return ( FICHES( I ).HG - PT( 1, 19 ), FICHES( I ).HG + FICHES( I ).TAILLE + PT( 2, 2 ) );
  end STRUCTURE;

  function  RANG ( I :POSITIVE ) return NATURAL is
  begin
    for K in 1 .. NB loop
      if ORDRE( K ) = I then return K; end if;
    end loop;
    return 0;
  end RANG;

  function  PREMIERE_VISIBLE return NATURAL is
  begin
    for K in 1 .. NB loop
      if FICHES( ORDRE( K ) ).VUE then return ORDRE( K ); end if;
    end loop;
    return 0;
  end PREMIERE_VISIBLE;

  function  VISIBLE_APRES ( I :POSITIVE ) return NATURAL is							--| LA PREMIERE VISIBLE DERRIERE I
  begin
    for K in RANG( I ) + 1 .. NB loop
      if FICHES( ORDRE( K ) ).VUE then return ORDRE( K ); end if;
    end loop;
    return 0;
  end VISIBLE_APRES;

  procedure OTE ( I :POSITIVE ) is
    R			  : constant NATURAL	  := RANG( I );
  begin
    if R = 0 then return; end if;
    for K in R .. NB - 1 loop
      ORDRE( K ) := ORDRE( K + 1 );
    end loop;
    NB := NB - 1;
  end OTE;

  procedure INSERE ( I :POSITIVE; R :POSITIVE ) is							--| AU RANG R
  begin
    for K in reverse R .. NB loop
      ORDRE( K + 1 ) := ORDRE( K );
    end loop;
    ORDRE( R ) := I;
    NB := NB + 1;
  end INSERE;

  function  LIBRE return NATURAL is
  begin
    for I in FICHES'RANGE loop
      if RANG( I ) = 0 then return I; end if;
    end loop;
    return 0;
  end LIBRE;

  function  FICHE_DE ( W :WINDOW ) return NATURAL is
  begin
    if W = NO_WINDOW then return 0; end if;
    for K in 1 .. NB loop
      if FICHES( ORDRE( K ) ).W = W then return ORDRE( K ); end if;
    end loop;
    return 99;
  end FICHE_DE;

  procedure ZONE_TOUCHEE ( P :POINT; I :out NATURAL; Z :out WIN_ZONE ) is					--| LA FENETRE ET LA ZONE QUE FIND_WINDOW DOIT
    S			  : RECT;									--| RENDRE
  begin
    for K in 1 .. NB loop
      if FICHES( ORDRE( K ) ).VUE then
        S := STRUCTURE( ORDRE( K ) );
        if DANS( P, ( S.TOP_LEFT, ( V => S.TOP_LEFT.V + 19, H => S.BOT_RIGHT.H ) ) ) then
          I := ORDRE( K );
          if DANS( P, ( S.TOP_LEFT + PT( 9, 4 ), S.TOP_LEFT + PT( 20, 15 ) ) ) then Z := IN_CLOSE;
          else Z := IN_DRAG;
          end if;
          return;
        elsif DANS( P, CONTENU( ORDRE( K ) ) ) then
          I := ORDRE( K ); Z := IN_CONTENT;
          return;
        end if;
      end if;
    end loop;
    I := 0; Z := IN_DESK;
  end ZONE_TOUCHEE;

  function  DEVANT ( P :POINT ) return NATURAL is								--| LA FENETRE VISIBLE DONT LA STRUCTURE EST
  begin												--| DEVANT EN P (0 : LE BUREAU)
    for K in 1 .. NB loop
      if FICHES( ORDRE( K ) ).VUE and then DANS( P, STRUCTURE( ORDRE( K ) ) ) then
        return ORDRE( K );
      end if;
    end loop;
    return 0;
  end DEVANT;

--______________________________________________________________________________________________________________________
--        LES MISES A JOUR ET LES ACTIVATIONS

  procedure SERT ( E :EVENT_RECORD ) is									--| UNE MISE A JOUR : LE CONTENU EN NOIR
    SAUVE			  : constant GRAF_PORT	  := GET_PORT;
    W			  : constant WINDOW		  := EN_FENETRE( E.MESSAGE );
  begin
    if E.WHAT = UPDATE_EVENT then
      MAJ_RECUES := MAJ_RECUES + 1;
      DERNIERE_MAJ := W;
      BEGIN_UPDATE( W );
      if W /= NO_WINDOW then
        SET_PORT( PORT_OF( W ) );
        FILL_RECT( PORT_OF( W ).all.all.O.PORT_RECT, PAT_BLACK );
      end if;
      END_UPDATE( W );
      SET_PORT( SAUVE );
    elsif E.WHAT = ACTIVATE_EVENT and NB_RECUES < RECUES'LAST then
      NB_RECUES := NB_RECUES + 1;
      RECUES( NB_RECUES ) := ( W, E.MODIF( ACTIVATION ) );
    end if;
  end SERT;

  procedure SERVIR is										--| JUSQU'A DEUX EVENEMENTS NULS DE SUITE
    X			  : EVENT_RECORD;
    N			  : NATURAL		  := 0;
  begin
    NB_RECUES := 0; MAJ_RECUES := 0;
    for I in 1 .. 200 loop
      GET_NEXT_EVENT( EVERY_EVENT, X );
      SERT( X );
      if X.WHAT = NULL_EVENT then N := N + 1; else N := 0; end if;
      exit when N = 2;
    end loop;
  end SERVIR;

  function  PIXEL ( P :POINT ) return BOOLEAN is								--| UN POINT DE L'ECRAN (VRAI : NOIR)
    SAUVE			  : constant GRAF_PORT	  := GET_PORT;
    B			  : BOOLEAN;
  begin
    SET_PORT( GET_W_MGR_PORT );
    B := GET_PIXEL( P.H, P.V );
    SET_PORT( SAUVE );
    return B;
  end PIXEL;

--______________________________________________________________________________________________________________________
--        LE CONTROLE APRES CHAQUE OPERATION

  function  CONTROLE ( OU :STRING ) return BOOLEAN is							--| FAUX AU PREMIER ECART (UNE LIGNE D'ECHEC)
    NOUVELLE		  : constant NATURAL	  := ALLUMEE;
    ATTENDUES		  : array ( 1 .. 2 ) of ACTIVATION_RECUE;
    NA			  : NATURAL		  := 0;
    function  KO ( S :STRING ) return BOOLEAN is
    begin
      ECHEC( OU & " : " & S );
      return FALSE;
    end KO;
  begin
    SERVIR;

    if NOUVELLE /= ACTIVE then									--| LES ACTIVATIONS
      if ACTIVE /= 0 and then RANG( ACTIVE ) /= 0 then
        NA := NA + 1; ATTENDUES( NA ) := ( FICHES( ACTIVE ).W, FALSE );
      end if;
      if NOUVELLE /= 0 then
        NA := NA + 1; ATTENDUES( NA ) := ( FICHES( NOUVELLE ).W, TRUE );
      end if;
    end if;
    declare
      OK			  : BOOLEAN		  := NB_RECUES = NA;
      function  QUI ( W :WINDOW; A :BOOLEAN ) return STRING is
      begin
        if A then return "ACTIVATION DE " & NOM( FICHE_DE( W ) ); end if;
        return "DESACTIVATION DE " & NOM( FICHE_DE( W ) );
      end QUI;
      function  LISTE_RECUE return STRING is
      begin
        if NB_RECUES = 0 then return "RIEN"; end if;
        if NB_RECUES = 1 then return QUI( RECUES( 1 ).W, RECUES( 1 ).ACTIVE ); end if;
        return QUI( RECUES( 1 ).W, RECUES( 1 ).ACTIVE ) & " PUIS " & QUI( RECUES( 2 ).W, RECUES( 2 ).ACTIVE );
      end LISTE_RECUE;
      function  LISTE_ATTENDUE return STRING is
      begin
        if NA = 0 then return "RIEN"; end if;
        if NA = 1 then return QUI( ATTENDUES( 1 ).W, ATTENDUES( 1 ).ACTIVE ); end if;
        return QUI( ATTENDUES( 1 ).W, ATTENDUES( 1 ).ACTIVE ) & " PUIS " & QUI( ATTENDUES( 2 ).W, ATTENDUES( 2 ).ACTIVE );
      end LISTE_ATTENDUE;
    begin
      for K in 1 .. NA loop
        exit when not OK;
        OK := RECUES( K ).W = ATTENDUES( K ).W and RECUES( K ).ACTIVE = ATTENDUES( K ).ACTIVE;
      end loop;
      ACTIVE := NOUVELLE;
      if not OK then
        return KO( "ACTIVATIONS : " & LISTE_RECUE & " AU LIEU DE " & LISTE_ATTENDUE );
      end if;
    end;

    for K in 1 .. NB loop										--| L'ALLUMAGE
      if HILITED( FICHES( ORDRE( K ) ).W ) /= ( ORDRE( K ) = NOUVELLE ) then
        return KO( NOM( ORDRE( K ) ) & " HILITED " & BOOLEAN'IMAGE( HILITED( FICHES( ORDRE( K ) ).W ) )
                   & " (LA FENETRE ACTIVE EST " & NOM( NOUVELLE ) & ")" );
      end if;
    end loop;
    if FICHE_DE( FRONT_WINDOW ) /= PREMIERE_VISIBLE then
      return KO( "FRONT_WINDOW REND " & NOM( FICHE_DE( FRONT_WINDOW ) ) & " AU LIEU DE " & NOM( PREMIERE_VISIBLE ) );
    end if;

    if NB > 0 then											--| LA LISTE
      declare
        W			  : WINDOW		  := FICHES( ORDRE( 1 ) ).W;
      begin
        for K in 2 .. NB loop
          W := NEXT_OF( W );
          if W /= FICHES( ORDRE( K ) ).W then
            return KO( "LA LISTE : APRES " & NOM( ORDRE( K - 1 ) ) & ", " & NOM( FICHE_DE( W ) ) & " AU LIEU DE "
                       & NOM( ORDRE( K ) ) );
          end if;
        end loop;
        if NEXT_OF( W ) /= NO_WINDOW then
          return KO( "LA LISTE : " & NOM( FICHE_DE( NEXT_OF( W ) ) ) & " APRES LA DERNIERE, " & NOM( ORDRE( NB ) ) );
        end if;
      end;
    end if;

    for K in 1 .. NB loop										--| LES REGIONS VISIBLES
      declare
        I			  : constant POSITIVE	  := ORDRE( K );
        R			  : RGN_HDL		  := NEW_RGN;
        T			  : RGN_HDL		  := NEW_RGN;
        S			  : RECT;
        BON		  : BOOLEAN;
      begin
        if FICHES( I ).VUE then
          RECT_RGN( R, ( PT( 0, 0 ), FICHES( I ).TAILLE ) );
          for J in 1 .. K - 1 loop
            if FICHES( ORDRE( J ) ).VUE then
              S := STRUCTURE( ORDRE( J ) );
              RECT_RGN( T, ( S.TOP_LEFT - FICHES( I ).HG, S.BOT_RIGHT - FICHES( I ).HG ) );
              DIFF_RGN( R, T, R );
            end if;
          end loop;
        end if;
        BON := EQUAL_RGN( R, PORT_OF( FICHES( I ).W ).all.all.O.VIS_RGN );
        DISPOSE_RGN( R ); DISPOSE_RGN( T );
        if not BON then
          return KO( "LA REGION VISIBLE DE " & NOM( I ) & " (VISIBLE " & BOOLEAN'IMAGE( FICHES( I ).VUE ) & ")" );
        end if;
      end;
    end loop;

    declare											--| FIND_WINDOW
      C			  : RECT;
      function  ESSAIE ( P :POINT ) return BOOLEAN is
        W			  : WINDOW;
        Z, ZA		  : WIN_ZONE;
        IA		  : NATURAL;
      begin
        FIND_WINDOW( P, W, Z );
        ZONE_TOUCHEE( P, IA, ZA );
        if FICHE_DE( W ) /= IA or Z /= ZA then
          return KO( "FIND_WINDOW" & IMG( P ) & " : " & NOM( FICHE_DE( W ) ) & " " & WIN_ZONE'IMAGE( Z ) & " AU LIEU DE "
                     & NOM( IA ) & " " & WIN_ZONE'IMAGE( ZA ) );
        end if;
        return TRUE;
      end ESSAIE;
    begin
      for K in 1 .. NB loop
        C := CONTENU( ORDRE( K ) );
        if not ESSAIE( PT( INTEGER( C.TOP_LEFT.H + C.BOT_RIGHT.H ) / 2, INTEGER( C.TOP_LEFT.V + C.BOT_RIGHT.V ) / 2 ) )
           or else not ESSAIE( C.TOP_LEFT + PT( 40, -10 ) ) or else not ESSAIE( C.TOP_LEFT + PT( 2, 2 ) )
        then
          return FALSE;
        end if;
      end loop;
      for N in 1 .. 12 loop
        if not ESSAIE( PT( INTEGER( ENTRE( 0, 900 ) ), INTEGER( ENTRE( 30, 600 ) ) ) ) then return FALSE; end if;
      end loop;
    end;

    declare											--| L'ECRAN
      C, S		  : RECT;
      P			  : POINT;
      I			  : POSITIVE;
      function  VOIT ( P :POINT; NOIR :BOOLEAN; QUOI :STRING ) return BOOLEAN is
      begin
        if PIXEL( P ) /= NOIR then
          return KO( "L'ECRAN EN " & IMG( P ) & " (" & QUOI & ") EST " & BOOLEAN'IMAGE( not NOIR ) & " AU LIEU DE "
                     & BOOLEAN'IMAGE( NOIR ) & " (VRAI : NOIR)" );
        end if;
        return TRUE;
      end VOIT;
    begin
      for K in 1 .. NB loop
        I := ORDRE( K );
        if FICHES( I ).VUE then
          C := CONTENU( I ); S := STRUCTURE( I );
          P := PT( INTEGER( C.TOP_LEFT.H + C.BOT_RIGHT.H ) / 2, INTEGER( C.TOP_LEFT.V + C.BOT_RIGHT.V ) / 2 );
          if DEVANT( P ) = I and then not VOIT( P, TRUE, "LE CONTENU DE " & NOM( I ) ) then return FALSE; end if;
          P := C.TOP_LEFT + PT( 1, 1 );
          if DEVANT( P ) = I and then not VOIT( P, TRUE, "LE CONTENU DE " & NOM( I ) ) then return FALSE; end if;
          P := C.BOT_RIGHT - PT( 2, 2 );
          if DEVANT( P ) = I and then not VOIT( P, TRUE, "LE CONTENU DE " & NOM( I ) ) then return FALSE; end if;
          P := S.TOP_LEFT + PT( 3, 2 );
          if DEVANT( P ) = I and then not VOIT( P, FALSE, "LA BARRE DE TITRE DE " & NOM( I ) ) then return FALSE; end if;
          P := S.TOP_LEFT + PT( 3, 4 );
          if DEVANT( P ) = I and then not VOIT( P, I = NOUVELLE, "LES RAYURES DE " & NOM( I ) ) then return FALSE; end if;
        end if;
      end loop;
      for N in 1 .. 16 loop
        P := PT( INTEGER( ENTRE( 0, 1000 ) ), INTEGER( ENTRE( 30, 760 ) ) );
        if DEVANT( P ) = 0 and DEVANT( P + PT( 1, 0 ) ) = 0 then
          if PIXEL( P ) = PIXEL( P + PT( 1, 0 ) ) then
            return KO( "L'ECRAN EN " & IMG( P ) & " : PAS LE GRIS DU BUREAU" );
          end if;
        end if;
      end loop;
    end;
    return TRUE;
  end CONTROLE;

  procedure CONTROLE ( OU :STRING ) is
    B			  : BOOLEAN;
  begin
    B := CONTROLE( OU );
  end CONTROLE;

--______________________________________________________________________________________________________________________
--        LES OPERATIONS, SUR LE SYSTEME ET LE MODELE

  procedure NOUVELLE ( I :POSITIVE; HG, TAILLE :POINT; VUE :BOOLEAN; DERRIERE :NATURAL ) is			--| DERRIERE 0 : DEVANT
    B			  : WINDOW		  := NO_WINDOW;
  begin
    if DERRIERE /= 0 then B := FICHES( DERRIERE ).W; end if;
    FICHES( I ) := ( NO_WINDOW, VUE, HG, TAILLE );
    FICHES( I ).W := NEW_WINDOW( ( HG, HG + TAILLE ), NOM( I ), VUE, DOCUMENT_NO_GROW, B, TRUE, null );
    if DERRIERE = 0 then INSERE( I, 1 );
    else INSERE( I, RANG( DERRIERE ) + 1 );
    end if;
    if VUE then ALLUMEE := PREMIERE_VISIBLE; end if;
  end NOUVELLE;

  procedure DETRUIT ( I :POSITIVE ) is
  begin
    DISPOSE_WINDOW( FICHES( I ).W );
    OTE( I );
    ALLUMEE := PREMIERE_VISIBLE;
  end DETRUIT;

  procedure FERME ( I :POSITIVE ) is
  begin
    CLOSE_WINDOW( FICHES( I ).W );
    if NB_FERMEES < FERMEES'LAST then
      NB_FERMEES := NB_FERMEES + 1;
      FERMEES( NB_FERMEES ) := FICHES( I ).W;
    end if;
    OTE( I );
    ALLUMEE := PREMIERE_VISIBLE;
  end FERME;

  procedure CACHE ( I :POSITIVE ) is
    J			  : NATURAL;
  begin
    HIDE_WINDOW( FICHES( I ).W );
    if I = PREMIERE_VISIBLE then									--| LA PREMIERE VISIBLE DE DERRIERE PASSE
      J := VISIBLE_APRES( I );									--| DEVANT
      if J /= 0 then OTE( J ); INSERE( J, RANG( I ) ); end if;						--| (JUSTE DEVANT ELLE)
    end if;
    FICHES( I ).VUE := FALSE;
    ALLUMEE := PREMIERE_VISIBLE;
  end CACHE;

  procedure MONTRE ( I :POSITIVE ) is
  begin
    SHOW_WINDOW( FICHES( I ).W );
    FICHES( I ).VUE := TRUE;
    ALLUMEE := PREMIERE_VISIBLE;
  end MONTRE;

  procedure CHOISIT ( I :POSITIVE ) is
  begin
    SELECT_WINDOW( FICHES( I ).W );
    OTE( I ); INSERE( I, 1 );
    ALLUMEE := I;
  end CHOISIT;

  procedure AVANCE ( I :POSITIVE ) is
  begin
    BRING_TO_FRONT( FICHES( I ).W );
    OTE( I ); INSERE( I, 1 );
  end AVANCE;

  procedure RECULE ( I :POSITIVE; B :NATURAL ) is								--| B 0 : AU FOND
    AVANT			  : constant NATURAL	  := RANG( I );
  begin
    if B = 0 then
      SEND_BEHIND( FICHES( I ).W, NO_WINDOW );
      OTE( I ); INSERE( I, NB + 1 );
    else
      SEND_BEHIND( FICHES( I ).W, FICHES( B ).W );
      if B /= I then OTE( I ); INSERE( I, RANG( B ) + 1 ); end if;
    end if;
    if RANG( I ) /= AVANT then ALLUMEE := PREMIERE_VISIBLE; end if;						--| L'ORDRE A CHANGE
  end RECULE;

  procedure DEPLACE ( I :POSITIVE; HG :POINT; DEVANT :BOOLEAN ) is
  begin
    MOVE_WINDOW( FICHES( I ).W, HG, DEVANT );
    FICHES( I ).HG := HG;
    if DEVANT then OTE( I ); INSERE( I, 1 ); ALLUMEE := I; end if;
  end DEPLACE;

  procedure RETAILLE ( I :POSITIVE; TAILLE :POINT ) is
    SAUVE			  : constant GRAF_PORT	  := GET_PORT;
  begin
    SET_PORT( PORT_OF( FICHES( I ).W ) );
    SIZE_WINDOW( FICHES( I ).W, TAILLE, TRUE );
    SET_PORT( SAUVE );
    FICHES( I ).TAILLE := TAILLE;
  end RETAILLE;

  procedure TOUT_DETRUIRE is
  begin
    while NB > 0 loop
      DETRUIT( ORDRE( 1 ) );
    end loop;
    for K in 1 .. NB_FERMEES loop
      DISPOSE_WINDOW( FERMEES( K ) );
    end loop;
    NB_FERMEES := 0;
    SET_PORT( GET_W_MGR_PORT );
    SERVIR;
    ACTIVE := 0; ALLUMEE := 0;
  end TOUT_DETRUIRE;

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
    NB := 0; ACTIVE := 0; ALLUMEE := 0; NB_FERMEES := 0;
    SET_PORT( GET_W_MGR_PORT );
    SERVIR;
  end DEBUT;

--______________________________________________________________________________________________________________________

  procedure CACHEES is
  begin
    SCENE( 1, "LA LISTE ET LES FENETRES CACHEES : HIDE_WINDOW, SHOW_WINDOW, LA FENETRE ACTIVE, FIND_WINDOW, LA VISIBILITE" );
    DEBUT;
    NOUVELLE( 1, PT( 60, 80 ), PT( 260, 150 ), TRUE, 0 );	CONTROLE( "NOUVELLE F1" );
    NOUVELLE( 2, PT( 160, 140 ), PT( 260, 150 ), TRUE, 0 ); CONTROLE( "NOUVELLE F2" );
    NOUVELLE( 3, PT( 260, 200 ), PT( 260, 150 ), TRUE, 0 ); CONTROLE( "NOUVELLE F3" );
    NOUVELLE( 4, PT( 360, 260 ), PT( 260, 150 ), TRUE, 0 ); CONTROLE( "NOUVELLE F4" );
    CACHE( 2 );    CONTROLE( "F2 (AU MILIEU) CACHEE" );
    MONTRE( 2 );   CONTROLE( "F2 MONTREE (A SA PLACE)" );
    CACHE( 4 );    CONTROLE( "F4 (ACTIVE) CACHEE : F3 PASSE DEVANT" );
    CACHE( 3 );    CONTROLE( "F3 (ACTIVE) CACHEE : F2 PASSE DEVANT" );
    CHOISIT( 1 );  CONTROLE( "SELECT_WINDOW( F1 ), F3 ET F4 CACHEES" );
    MONTRE( 4 );   CONTROLE( "F4 MONTREE (DERRIERE F1 ET F2)" );
    CACHE( 1 );    CONTROLE( "F1 (ACTIVE) CACHEE" );
    MONTRE( 3 );   CONTROLE( "F3 MONTREE" );
    DETRUIT( 2 );  CONTROLE( "F2 (ACTIVE) DETRUITE" );
    DETRUIT( 1 );  CONTROLE( "F1 (CACHEE) DETRUITE" );
    TOUT_DETRUIRE;
  end CACHEES;

--______________________________________________________________________________________________________________________

  procedure L_ORDRE is
  begin
    SCENE( 2, "L'ORDRE : SELECT_WINDOW, BRING_TO_FRONT, SEND_BEHIND (NO_WINDOW : AU FOND), NEW_WINDOW DERRIERE" );
    DEBUT;
    NOUVELLE( 1, PT( 60, 80 ), PT( 260, 150 ), TRUE, 0 );	CONTROLE( "NOUVELLE F1" );
    NOUVELLE( 2, PT( 160, 140 ), PT( 260, 150 ), TRUE, 0 ); CONTROLE( "NOUVELLE F2" );
    NOUVELLE( 3, PT( 260, 200 ), PT( 260, 150 ), TRUE, 0 ); CONTROLE( "NOUVELLE F3" );
    NOUVELLE( 4, PT( 120, 300 ), PT( 260, 150 ), TRUE, 2 ); CONTROLE( "NOUVELLE F4 DERRIERE F2" );
    RECULE( 3, 1 );	 CONTROLE( "SEND_BEHIND( F3 (ACTIVE), F1 )" );
    RECULE( 2, 0 );	 CONTROLE( "SEND_BEHIND( F2 (ACTIVE), NO_WINDOW ) : AU FOND" );
    RECULE( 4, 4 );	 CONTROLE( "SEND_BEHIND( F4, F4 ) : RIEN" );
    RECULE( 1, 3 );	 CONTROLE( "SEND_BEHIND( F1, F3 )" );
    AVANCE( 2 );	 CONTROLE( "BRING_TO_FRONT( F2 ) : NI ALLUMAGE NI ACTIVATION (F2 EST LA PREMIERE VISIBLE, F4 RESTE ALLUMEE)" );
    CHOISIT( 3 );	 CONTROLE( "SELECT_WINDOW( F3 )" );
    CACHE( 4 );	 CONTROLE( "F4 CACHEE" );
    RECULE( 3, 4 );	 CONTROLE( "SEND_BEHIND( F3 (ACTIVE), F4 (CACHEE) )" );
    DEPLACE( 1, PT( 400, 120 ), TRUE ); CONTROLE( "MOVE_WINDOW( F1, DEVANT )" );
    DEPLACE( 4, PT( 30, 60 ), FALSE );	SERVIR;								--| UNE FENETRE CACHEE DEPLACEE : RIEN A
    VERIFIE( MAJ_RECUES = 0, "MOVE_WINDOW( F4 (CACHEE) ) : " & IMG( LONG( MAJ_RECUES ) )				--| REPEINDRE, AUCUNE MISE A JOUR (LE
             & " MISE(S) A JOUR (SA PLACE A ETE BLANCHIE ET REPEINTE)" );					--| CONTROLE PRECEDENT LES A TOUTES SERVIES)
    CONTROLE( "MOVE_WINDOW( F4 (CACHEE) )" );
    MONTRE( 4 );	 CONTROLE( "F4 MONTREE" );
    RETAILLE( 2, PT( 120, 90 ) ); CONTROLE( "SIZE_WINDOW( F2 ) PLUS PETITE" );
    RETAILLE( 2, PT( 330, 200 ) ); CONTROLE( "SIZE_WINDOW( F2 ) PLUS GRANDE" );
    TOUT_DETRUIRE;
  end L_ORDRE;

--______________________________________________________________________________________________________________________

  procedure PORTS is
    W1, W2, W3		  : WINDOW;
    E			  : EVENT_RECORD;
    procedure SERVI_SANS ( W :WINDOW; OU :STRING ) is							--| LES MISES A JOUR SERVIES : AUCUNE POUR W
      X			  : EVENT_RECORD;
      N			  : NATURAL		  := 0;
    begin
      for I in 1 .. 200 loop
        GET_NEXT_EVENT( EVERY_EVENT, X );
        if X.WHAT = UPDATE_EVENT and then EN_FENETRE( X.MESSAGE ) = W then
          ECHEC( OU );
        end if;
        SERT( X );
        if X.WHAT = NULL_EVENT then N := N + 1; else N := 0; end if;
        exit when N = 2;
      end loop;
    end SERVI_SANS;
  begin
    SCENE( 3, "LES PORTS, LA DECOUPE, LE STYLO, LE TITRE, PIN_RECT, LA MEMOIRE" );
    DEBUT;
    W1 := NEW_WINDOW( ( PT( 40, 60 ), PT( 240, 160 ) ), "Un", TRUE, DOCUMENT_NO_GROW, NO_WINDOW, TRUE, null );
    W2 := NEW_WINDOW( ( PT( 400, 60 ), PT( 640, 200 ) ), "Fenetre", TRUE, DOCUMENT, NO_WINDOW, TRUE, null );
    W3 := NEW_WINDOW( ( PT( 100, 400 ), PT( 300, 500 ) ), "Alerte", TRUE, ALERT_FRAME, NO_WINDOW, FALSE, null );
    SERVIR;

    declare											--| SET_W_TITLE : LA DECOUPE DU PORT COURANT
      D			  : RGN_HDL		  := NEW_RGN;
      C			  : RGN_HDL;
    begin
      SET_PORT( PORT_OF( W1 ) );
      CLIP_RECT( ( PT( 5, 5 ), PT( 50, 40 ) ) );
      RECT_RGN( D, ( PT( 5, 5 ), PT( 50, 40 ) ) );
      SET_W_TITLE( W2, "Autre titre" );
      VERIFIE( GET_PORT = PORT_OF( W1 ), "SET_W_TITLE : LE PORT COURANT A CHANGE" );
      GET_CLIP( C );
      VERIFIE( EQUAL_RGN( C, D ), "SET_W_TITLE : LA DECOUPE DU PORT COURANT (UNE AUTRE FENETRE) A CHANGE" );
      CLIP_RECT( PORT_OF( W1 ).all.all.O.PORT_RECT );
      DISPOSE_RGN( C ); DISPOSE_RGN( D );
    end;

    declare											--| GET_W_TITLE : COMPLETE A BLANC OU COUPE
      S3			  : STRING( 1 .. 3 );
      S14			  : STRING( 1 .. 14 );
    begin
      GET_W_TITLE( W2, S3 );
      VERIFIE( S3 = "Aut", "GET_W_TITLE DANS 3 CARACTERES : """ & S3 & """" );
      GET_W_TITLE( W2, S14 );
      VERIFIE( S14 = "Autre titre   ", "GET_W_TITLE DANS 14 CARACTERES : """ & S14 & """" );
    exception
      when others => ECHEC( "GET_W_TITLE DANS UNE CHAINE QUI N'A PAS LA LONGUEUR DU TITRE : EXCEPTION" );
    end;

    declare											--| GROW_WINDOW : LE STYLO DE LA FENETRE
      AVANT, APRES		  : PEN_STATE;
      R			  : POINT;
    begin
      SET_PORT( PORT_OF( W2 ) );
      AVANT := GET_PEN_STATE;
      SET_PORT( PORT_OF( W1 ) );
      R := GROW_WINDOW( W2, GET_MOUSE, ( PT( 50, 50 ), PT( 600, 400 ) ) );					--| BOUTON RELACHE, SOURIS IMMOBILE : UN TOUR
      VERIFIE( GET_PORT = PORT_OF( W1 ), "GROW_WINDOW : LE PORT COURANT A CHANGE" );
      SET_PORT( PORT_OF( W2 ) );
      APRES := GET_PEN_STATE;
      VERIFIE( APRES = AVANT, "GROW_WINDOW : LE STYLO DE LA FENETRE A CHANGE (MODE "
               & IMG( SHORT( TRANSFER_MODE'POS( APRES.PN_MODE ) ) ) & " AU LIEU DE "
               & IMG( SHORT( TRANSFER_MODE'POS( AVANT.PN_MODE ) ) ) & ")" );
      VERIFIE( R = PT( 240, 140 ), "GROW_WINDOW SANS MOUVEMENT : " & IMG( R ) & " AU LIEU DE (240,140)" );
    end;

    declare											--| FIND_WINDOW SUR UNE ALERTE : LE PORT
      W			  : WINDOW;
      Z			  : WIN_ZONE;
    begin
      SET_PORT( PORT_OF( W1 ) );
      FIND_WINDOW( PT( 200, 450 ), W, Z );
      VERIFIE( W = W3 and Z = IN_CONTENT, "FIND_WINDOW DANS L'ALERTE : " & WIN_ZONE'IMAGE( Z ) );
      VERIFIE( GET_PORT = PORT_OF( W1 ), "FIND_WINDOW SUR UNE ALERTE : LE PORT COURANT EST DEVENU CELUI DE L'ALERTE" );
    end;

    begin												--| HILITE_WINDOW( NO_WINDOW )
      HILITE_WINDOW( NO_WINDOW, TRUE );
    exception
      when others => ECHEC( "HILITE_WINDOW( NO_WINDOW ) : EXCEPTION" );
    end;

    VERIFIE( PIN_RECT( ( PT( 10, 10 ), PT( 20, 20 ) ), PT( 20, 25 ) ) = PT( 19, 19 ),
             "PIN_RECT( (10,10)-(20,20), (20,25) ) : "
             & IMG( PIN_RECT( ( PT( 10, 10 ), PT( 20, 20 ) ), PT( 20, 25 ) ) ) & " AU LIEU DE (19,19)" );
    VERIFIE( PIN_RECT( ( PT( 10, 10 ), PT( 20, 20 ) ), PT( 5, 15 ) ) = PT( 10, 15 ), "PIN_RECT A GAUCHE" );

    declare											--| SIZE_WINDOW : LE PORT COURANT N'EST PAS
      W4 : WINDOW := NEW_WINDOW( ( PT( 40, 200 ), PT( 380, 380 ) ), "Quatre", TRUE, DOCUMENT_NO_GROW, W3, TRUE, null );
      T4 : constant POINT := PORT_OF( W4 ).all.all.O.PORT_RECT.BOT_RIGHT - PORT_OF( W4 ).all.all.O.PORT_RECT.TOP_LEFT;
      T2 : POINT;
    begin												--| CELUI DE LA FENETRE. W4, DERRIERE
      SERVIR;											--| L'ALERTE, EST ASSEZ GRANDE POUR QUE LES
      SET_PORT( PORT_OF( W4 ) );									--| BARRES DE F2, EN COORDONNEES LOCALES,
      SIZE_WINDOW( W2, PT( 260, 160 ), TRUE );								--| TOMBENT DANS SON CONTENU
      VERIFIE( GET_PORT = PORT_OF( W4 ), "SIZE_WINDOW : LE PORT COURANT A CHANGE" );
      T2 := PORT_OF( W2 ).all.all.O.PORT_RECT.BOT_RIGHT - PORT_OF( W2 ).all.all.O.PORT_RECT.TOP_LEFT;
      VERIFIE( T2 = PT( 260, 160 ), "SIZE_WINDOW( F2 ) AVEC LE PORT D'UNE AUTRE : F2 MESURE " & IMG( T2 ) );
      VERIFIE( PORT_OF( W4 ).all.all.O.PORT_RECT.BOT_RIGHT - PORT_OF( W4 ).all.all.O.PORT_RECT.TOP_LEFT = T4,
               "SIZE_WINDOW( F2 ) AVEC LE PORT D'UNE AUTRE : LE PORT DE L'AUTRE EST RETAILLE" );
      SERVI_SANS( W4, "SIZE_WINDOW( F2 ) AVEC LE PORT D'UNE AUTRE : UNE MISE A JOUR POUR L'AUTRE, QUI N'A PAS BOUGE" );
      SET_PORT( PORT_OF( W1 ) );
      DISPOSE_WINDOW( W4 );
      SERVIR;
    end;
    SIZE_WINDOW( W2, PT( 300, 200 ), FALSE );
    SERVI_SANS( W2, "SIZE_WINDOW( F2, F_UPDATE => FALSE ) : UNE MISE A JOUR POUR F2" );

    declare											--| DISPOSE_WINDOW DU PORT COURANT, QUI
      F			  : WINDOW;								--| N'EST PAS LA FENETRE DE DEVANT
    begin
      SELECT_WINDOW( W2 );
      SET_PORT( PORT_OF( W1 ) );
      DISPOSE_WINDOW( W1 );
      F := FRONT_WINDOW;
      VERIFIE( F /= NO_WINDOW and then GET_PORT = PORT_OF( F ),
               "DISPOSE_WINDOW DE LA FENETRE DU PORT COURANT (DERRIERE) : LE PORT N'EST PAS CELUI DE LA FENETRE DE DEVANT" );
    exception
      when others => ECHEC( "DISPOSE_WINDOW DE LA FENETRE DU PORT COURANT (DERRIERE) : EXCEPTION" );
    end;
    SET_PORT( GET_W_MGR_PORT );
    DISPOSE_WINDOW( W2 ); DISPOSE_WINDOW( W3 );
    SERVIR;

    declare											--| LA MEMOIRE : CREER ET DETRUIRE NE LAISSE
      AVANT, APRES		  : SBYTES;								--| RIEN
      W			  : WINDOW;
      procedure TOUR is
      begin
        for I in 1 .. 20 loop
          W := NEW_WINDOW( ( PT( 300, 300 ), PT( 500, 400 ) ), "Passante", TRUE, DOCUMENT, NO_WINDOW, TRUE, null );
          SET_W_TITLE( W, "Un titre plus long que le premier" );
          DISPOSE_WINDOW( W );
        end loop;
        SET_PORT( GET_W_MGR_PORT );
        SERVIR;
      end TOUR;
    begin
      TOUR;
      AVANT := FREE_MEM;
      TOUR;
      APRES := FREE_MEM;
      VERIFIE( APRES = AVANT, "20 FENETRES CREEES ET DETRUITES : " & IMG( LONG( AVANT - APRES ) ) & " OCTETS PERDUS" );
    end;
    DEBUT;
  end PORTS;

--______________________________________________________________________________________________________________________

  procedure CADRES is
    type GENRE		  is ( DOC, DOC_SANS, ALERTE, SIMPLE, OMBRE, RONDE );
    CODES			  : constant array ( GENRE ) of SHORT
                                := ( DOCUMENT, DOCUMENT_NO_GROW, ALERT_FRAME, SIMPLE_FRAME, SHADED_FRAME, ROUND_CORNER );
    W			  : array ( GENRE ) of WINDOW;
    HG			  : POINT;
    B			  : RECT;
  begin
    SCENE( 4, "LES CADRES : DOCUMENT, ALERTE, SIMPLE, OMBRE, COINS RONDS ; LE TRACE SUIT LA REGION DE STRUCTURE" );
    DEBUT;
    for G in GENRE loop
      HG := PT( 40 + 320 * ( GENRE'POS( G ) mod 3 ), 80 + 250 * ( GENRE'POS( G ) / 3 ) );
      W( G ) := NEW_WINDOW( ( HG, HG + PT( 240, 140 ) ), GENRE'IMAGE( G ), TRUE, CODES( G ), NO_WINDOW, TRUE, null );
    end loop;
    SELECT_WINDOW( W( RONDE ) );
    SERVIR;
    for G in GENRE loop
      B := GET_W_STRUC_RGN( W( G ) ).all.all.E;
      HG := PORT_OF( W( G ) ).all.all.O.PORT_RECT.TOP_LEFT;
      declare
        SAUVE		  : constant GRAF_PORT	  := GET_PORT;
      begin
        SET_PORT( PORT_OF( W( G ) ) );
        HG := LOCAL_TO_GLOBAL( HG );
        SET_PORT( SAUVE );
      end;
      declare
        MH		  : constant INTEGER	  := INTEGER( B.TOP_LEFT.H + B.BOT_RIGHT.H ) / 2;
        MV		  : constant INTEGER	  := INTEGER( B.TOP_LEFT.V + B.BOT_RIGHT.V ) / 2;
        procedure BORD ( P :POINT; QUEL :STRING ) is
        begin
          VERIFIE( PIXEL( P ), GENRE'IMAGE( G ) & " : LE BORD " & QUEL & " DE LA STRUCTURE " & IMG( P ) & " N'EST PAS TRACE" );
        end BORD;
      begin
        BORD( PT( MH, INTEGER( B.TOP_LEFT.V ) ), "HAUT" );
        BORD( PT( INTEGER( B.TOP_LEFT.H ), MV ), "GAUCHE" );
        BORD( PT( MH, INTEGER( B.BOT_RIGHT.V ) - 1 ), "BAS" );
        BORD( PT( INTEGER( B.BOT_RIGHT.H ) - 1, MV ), "DROIT" );
        VERIFIE( PIXEL( HG + PT( 30, 30 ) ), GENRE'IMAGE( G ) & " : LE CONTENU N'EST PAS NOIR" );
        if G = RONDE then
          VERIFIE( not PT_IN_RGN( B.TOP_LEFT, GET_W_STRUC_RGN( W( G ) ) ),
                   "RONDE : LE COIN " & IMG( B.TOP_LEFT ) & " EST DANS LA STRUCTURE (LES COINS NE SONT PAS RONDS)" );
          VERIFIE( PIXEL( B.TOP_LEFT ) /= PIXEL( B.TOP_LEFT + PT( 1, 0 ) ),
                   "RONDE : LE COIN " & IMG( B.TOP_LEFT ) & " N'EST PAS LE GRIS DU BUREAU" );
          VERIFIE( PIXEL( PT( INTEGER( B.TOP_LEFT.H ) + 30, INTEGER( B.TOP_LEFT.V ) + 5 ) ),
                   "RONDE : LA BARRE DE TITRE DE LA FENETRE ACTIVE N'EST PAS NOIRE" );
          declare
            X		  : WINDOW;
            Z		  : WIN_ZONE;
          begin
            FIND_WINDOW( B.TOP_LEFT + PT( 30, 8 ), X, Z );
            VERIFIE( X = W( G ) and Z = IN_DRAG, "RONDE : FIND_WINDOW DANS LA BARRE DE TITRE : " & WIN_ZONE'IMAGE( Z ) );
            FIND_WINDOW( B.TOP_LEFT, X, Z );
            VERIFIE( X /= W( G ), "RONDE : FIND_WINDOW AU COIN " & IMG( B.TOP_LEFT ) & " REND LA FENETRE" );
          end;
        end if;
      end;
    end loop;
    for G in GENRE loop
      DISPOSE_WINDOW( W( G ) );
    end loop;
    DEBUT;
  end CADRES;

--______________________________________________________________________________________________________________________

  procedure FERMER is
  begin
    SCENE( 5, "CLOSE_WINDOW : LA FENETRE DISPARAIT, SA FICHE RESTE ; DISPOSE_WINDOW ENSUITE" );
    DEBUT;
    NOUVELLE( 1, PT( 60, 80 ), PT( 260, 150 ), TRUE, 0 );	CONTROLE( "NOUVELLE F1" );
    NOUVELLE( 2, PT( 160, 140 ), PT( 260, 150 ), TRUE, 0 ); CONTROLE( "NOUVELLE F2" );
    NOUVELLE( 3, PT( 500, 300 ), PT( 260, 150 ), TRUE, 0 ); CONTROLE( "NOUVELLE F3" );
    SET_W_REF_CON( FICHES( 3 ).W, EN_POIGNEE( FICHES( 1 ).W ) );
    FERME( 3 );  CONTROLE( "F3 (ACTIVE) FERMEE" );
    VERIFIE( MEMORY."="( GET_W_REF_CON( FERMEES( 1 ) ), EN_POIGNEE( FICHES( 1 ).W ) ),
             "F3 FERMEE : SA FICHE N'EST PLUS LISIBLE" );
    FERME( 1 );  CONTROLE( "F1 (DERRIERE) FERMEE" );
    begin
      CLOSE_WINDOW( FERMEES( 2 ) );
    exception
      when others => ECHEC( "CLOSE_WINDOW D'UNE FENETRE DEJA FERMEE : EXCEPTION" );
    end;
    CONTROLE( "F1 FERMEE DEUX FOIS" );
    TOUT_DETRUIRE;
  exception
    when others => ECHEC( "EXCEPTION" ); NB := 0; NB_FERMEES := 0;
  end FERMER;

--______________________________________________________________________________________________________________________

  procedure GLISSEMENTS is										--| LE SCRIPT AGIT SUR L'ECRAN XVFB A CHAQUE
    E			  : EVENT_RECORD;								--| "ACTION N"
    G, D			  : WINDOW;
    procedure ACTION ( N :POSITIVE ) is
    begin
      DIT( "ACTION" & POSITIVE'IMAGE( N ) );
    end ACTION;
    procedure ATTENDS ( T :EVENT_TYPE; OU :STRING ) is							--| LE PROCHAIN T (AU PLUS DIX SECONDES)
      FIN			  : constant CALENDAR.TIME	  := CALENDAR."+"( CALENDAR.CLOCK, 10.0 );
      X			  : EVENT_RECORD;
    begin
      loop
        GET_NEXT_EVENT( EVERY_EVENT, X );
        SERT( X );
        if X.WHAT = T then
          E := X;
          return;
        end if;
        if CALENDAR.">"( CALENDAR.CLOCK, FIN ) then
          ECHEC( OU & " : PAS DE " & EVENT_TYPE'IMAGE( T ) & " EN DIX SECONDES" );
          E := X;
          return;
        end if;
      end loop;
    end ATTENDS;
    function  HG_DE ( W :WINDOW ) return POINT is
      SAUVE		  : constant GRAF_PORT	  := GET_PORT;
      P			  : POINT;
    begin
      SET_PORT( PORT_OF( W ) );
      P := LOCAL_TO_GLOBAL( PORT_OF( W ).all.all.O.PORT_RECT.TOP_LEFT );
      SET_PORT( SAUVE );
      return P;
    end HG_DE;
  begin
    SCENE( 6, "LES GLISSEMENTS : GROW_WINDOW, DRAG_WINDOW, TRACK_GO_AWAY (ACTIONS DU SCRIPT PAR xdotool)" );
    DEBUT;
    SET_EVENT_MASK( EVERY_EVENT );
    G := NEW_WINDOW( ( PT( 100, 100 ), PT( 300, 220 ) ), "Retaille", TRUE, DOCUMENT, NO_WINDOW, TRUE, null );
    D := NEW_WINDOW( ( PT( 400, 100 ), PT( 600, 200 ) ), "Tirage", TRUE, DOCUMENT_NO_GROW, NO_WINDOW, TRUE, null );
    SELECT_WINDOW( G );
    SET_PORT( GET_W_MGR_PORT );
    SERVIR;

    declare											--| GROW_WINDOW : AU-DELA DU MAXIMUM, PUIS
      AVANT, APRES		  : PEN_STATE;								--| RETOUR
      R			  : POINT;
    begin
      SET_PORT( PORT_OF( G ) ); AVANT := GET_PEN_STATE; SET_PORT( GET_W_MGR_PORT );
      ACTION( 1 );
      ATTENDS( MOUSE_DOWN, "GROW_WINDOW" );
      DIT( "  (BOUTON ENFONCE EN " & IMG( E.WHERE ) & ")" );
      R := GROW_WINDOW( G, E.WHERE, ( PT( 100, 80 ), PT( 260, 200 ) ) );
      VERIFIE( R = PT( 238, 158 ), "GROW_WINDOW, LA SOURIS AU-DELA DU MAXIMUM PUIS RAMENEE : " & IMG( R )
               & " AU LIEU DE (238,158) (LA TAILLE NE SUIT PLUS LA SOURIS)" );
      VERIFIE( GET_PORT = GET_W_MGR_PORT, "GROW_WINDOW : LE PORT COURANT A CHANGE" );
      SET_PORT( PORT_OF( G ) ); APRES := GET_PEN_STATE; SET_PORT( GET_W_MGR_PORT );
      VERIFIE( APRES = AVANT, "GROW_WINDOW : LE STYLO DE LA FENETRE A CHANGE" );
    end;

    ACTION( 2 );											--| DRAG_WINDOW DE (+50, +50)
    ATTENDS( MOUSE_DOWN, "DRAG_WINDOW" );
    DRAG_WINDOW( D, E.WHERE, ECRAN );
    VERIFIE( HG_DE( D ) = PT( 450, 150 ), "DRAG_WINDOW : LE CONTENU EN " & IMG( HG_DE( D ) ) & " AU LIEU DE (450,150)" );
    VERIFIE( FRONT_WINDOW = D and HILITED( D ) and not HILITED( G ), "DRAG_WINDOW : LA FENETRE TIREE N'EST PAS CHOISIE" );
    VERIFIE( GET_PORT = GET_W_MGR_PORT, "DRAG_WINDOW : LE PORT COURANT A CHANGE" );
    SERVIR;

    ACTION( 3 );											--| TRACK_GO_AWAY : RELACHE DANS LA CASE
    ATTENDS( MOUSE_DOWN, "TRACK_GO_AWAY" );
    VERIFIE( TRACK_GO_AWAY( D, E.WHERE ), "TRACK_GO_AWAY RELACHE DANS LA CASE : FAUX" );
    ACTION( 4 );											--| TRACK_GO_AWAY : RELACHE DEHORS
    ATTENDS( MOUSE_DOWN, "TRACK_GO_AWAY" );
    VERIFIE( not TRACK_GO_AWAY( D, E.WHERE ), "TRACK_GO_AWAY RELACHE HORS DE LA CASE : VRAI" );
    VERIFIE( GET_PORT = GET_W_MGR_PORT, "TRACK_GO_AWAY : LE PORT COURANT A CHANGE" );
    ACTION( 5 );											--| FIN DES ACTIONS : LE POINTEUR RANGE
    delay 1.0;
    DISPOSE_WINDOW( G ); DISPOSE_WINDOW( D );
    DEBUT;
  end GLISSEMENTS;

--______________________________________________________________________________________________________________________

  procedure HASARDS is
    I, J			  : NATURAL;
    function  UNE return NATURAL is									--| UNE FICHE DE LA LISTE, AU HASARD
    begin
      if NB = 0 then return 0; end if;
      return ORDRE( 1 + HASARD( NB ) );
    end UNE;
    function  UNE_VUE ( V :BOOLEAN ) return NATURAL is							--| UNE FICHE VISIBLE (OU CACHEE)
      N			  : NATURAL		  := 0;
      K			  : NATURAL;
    begin
      for R in 1 .. NB loop
        if FICHES( ORDRE( R ) ).VUE = V then N := N + 1; end if;
      end loop;
      if N = 0 then return 0; end if;
      K := 1 + HASARD( N );
      for R in 1 .. NB loop
        if FICHES( ORDRE( R ) ).VUE = V then
          K := K - 1;
          if K = 0 then return ORDRE( R ); end if;
        end if;
      end loop;
      return 0;
    end UNE_VUE;
    function  PLACE return POINT is
    begin
      return PT( INTEGER( ENTRE( 10, 600 ) ), INTEGER( ENTRE( 45, 420 ) ) );
    end PLACE;
    function  TAILLE return POINT is
    begin
      return PT( INTEGER( ENTRE( 90, 300 ) ), INTEGER( ENTRE( 40, 200 ) ) );
    end TAILLE;
  begin
    SCENE( 7, "AU HASARD :" & INTEGER'IMAGE( NB_OPS ) & " OPERATIONS CONTRE LE MODELE (ARRET AU PREMIER ECART)" );
    DEBUT;
    for N in 1 .. NB_OPS loop
      declare
        OP		  : constant NATURAL	  := HASARD( 12 );
        DIT_OP		  : STRING( 1 .. 60 )	  := ( others => ' ' );
        L			  : NATURAL		  := 0;
        PORT_ATTENDU	  : GRAF_PORT		  := GET_W_MGR_PORT;
        procedure NOTE ( S :STRING ) is
        begin
          L := S'LENGTH; DIT_OP( 1 .. L ) := S;
        end NOTE;
      begin
        SET_PORT( GET_W_MGR_PORT );
        if NB = 0 or ( OP <= 1 and NB < MAXF ) then
          I := LIBRE;
          J := 0;
          if HASARD( 2 ) = 0 then J := UNE_VUE( TRUE ); end if;
          NOUVELLE( I, PLACE, TAILLE, HASARD( 5 ) /= 0, J );
          NOTE( "NEW_WINDOW " & NOM( I ) & " DERRIERE " & NOM( J ) & " VISIBLE " & BOOLEAN'IMAGE( FICHES( I ).VUE ) );
          PORT_ATTENDU := PORT_OF( FICHES( I ).W );
        elsif OP = 2 then
          I := UNE; NOTE( "DISPOSE_WINDOW " & NOM( I ) ); DETRUIT( I );
        elsif OP = 3 then
          I := UNE; NOTE( "CLOSE_WINDOW " & NOM( I ) ); FERME( I );
        elsif OP = 4 and UNE_VUE( TRUE ) /= 0 then
          I := UNE_VUE( TRUE ); NOTE( "HIDE_WINDOW " & NOM( I ) ); CACHE( I );
        elsif OP = 5 and UNE_VUE( FALSE ) /= 0 then
          I := UNE_VUE( FALSE ); NOTE( "SHOW_WINDOW " & NOM( I ) ); MONTRE( I );
        elsif OP = 6 and UNE_VUE( TRUE ) /= 0 then
          I := UNE_VUE( TRUE ); NOTE( "SELECT_WINDOW " & NOM( I ) ); CHOISIT( I );
          PORT_ATTENDU := PORT_OF( FICHES( I ).W );
        elsif OP = 7 then
          I := UNE; NOTE( "BRING_TO_FRONT " & NOM( I ) ); AVANCE( I );
        elsif OP = 8 then
          I := UNE;
          if HASARD( 4 ) = 0 then J := 0; else J := UNE; end if;
          NOTE( "SEND_BEHIND " & NOM( I ) & ", " & NOM( J ) ); RECULE( I, J );
        elsif OP = 9 then
          I := UNE;
          declare
            D		  : constant BOOLEAN	  := HASARD( 2 ) = 0 and FICHES( I ).VUE;
            P		  : constant POINT		  := PLACE;
          begin
            NOTE( "MOVE_WINDOW " & NOM( I ) & " EN " & IMG( P ) & " DEVANT " & BOOLEAN'IMAGE( D ) );
            DEPLACE( I, P, D );
          end;
        elsif OP = 10 then
          I := UNE;
          declare
            T		  : constant POINT		  := TAILLE;
          begin
            NOTE( "SIZE_WINDOW " & NOM( I ) & " " & IMG( T ) ); RETAILLE( I, T );
          end;
        else
          I := UNE; NOTE( "SET_W_TITLE " & NOM( I ) );
          SET_W_TITLE( FICHES( I ).W, "T" & IMG( LONG( N ) ) );
        end if;
        if GET_PORT /= PORT_ATTENDU then
          ECHEC( "OPERATION" & INTEGER'IMAGE( N ) & " (" & DIT_OP( 1 .. L ) & ") : LE PORT COURANT N'EST PAS CELUI ATTENDU" );
          exit;
        end if;
        exit when not CONTROLE( "OPERATION" & INTEGER'IMAGE( N ) & " (" & DIT_OP( 1 .. L ) & ")" );
      exception
        when others =>
          ECHEC( "OPERATION" & INTEGER'IMAGE( N ) & " (" & DIT_OP( 1 .. L ) & ") : EXCEPTION" );
          exit;
      end;
    end loop;
    begin
      TOUT_DETRUIRE;
    exception
      when others => ECHEC( "EN DETRUISANT LES FENETRES A LA FIN : EXCEPTION" );
    end;
  end HASARDS;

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
      TEXT_IO.OPEN( P, TEXT_IO.IN_FILE, "ESSAI_FENETRES.PARAM" );
      ENTIERS.GET( P, GRAINE ); ENTIERS.GET( P, NB_OPS ); ENTIERS.GET( P, SEULE );
      TEXT_IO.CLOSE( P );
    exception
      when others => null;
    end;
    GERME := LONG( GRAINE );

    if SEULE = 0 or SEULE = 1 then begin CACHEES;	    exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); NB := 0; end; end if;
    if SEULE = 0 or SEULE = 2 then begin L_ORDRE;	    exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); NB := 0; end; end if;
    if SEULE = 0 or SEULE = 3 then begin PORTS;	    exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); NB := 0; end; end if;
    if SEULE = 0 or SEULE = 4 then begin CADRES;	    exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); NB := 0; end; end if;
    if SEULE = 0 or SEULE = 5 then begin FERMER;	    exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); NB := 0; end; end if;
    if SEULE = 0 or SEULE = 6 then
      begin GLISSEMENTS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); DIT( "ACTION 5" ); NB := 0; end;
    end if;
    if SEULE = 0 or SEULE = 7 then begin HASARDS;	    exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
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

end	BANC_FENETRES;
