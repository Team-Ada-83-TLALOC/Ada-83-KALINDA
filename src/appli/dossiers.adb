--	DOSSIERS		APPLICATION D'ESSAI DU LOT 5F (BANC scripts/essai_x11.sh, SCENARIOS dossiers ET liste)
--
--	UN PROGRAMME CHANGE LE CATALOGUE PENDANT QUE LE BUREAU ET STANDARD FILE LE MONTRENT. DANS LA RACINE DU PREMIER
--	VOLUME MONTE, UN CLIC DANS SA FENETRE DETRUIT LE DOSSIER Vide (APRES SA NOTE), RENOMME Ancien EN Renomme, PUIS
--	RANGE Partant DANS Renomme ; UN SECOND CLIC LE TERMINE, COMME LA DEMANDE DE FIN DU BUREAU.

with UNCHECKED_CONVERSION;
with TYPES, MEMORY, KALINDA;
use  TYPES, KALINDA;

	procedure		DOSSIERS		is

  use DRAW, WINDOWS, EVENTS, FILES;

  function TO_WINDOW		is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

  CADRE				: constant RECT		:= ( TOP_LEFT=> ( H=> 640, V=> 540 ), BOT_RIGHT=> ( H=> 1000, V=> 640 ) );
  W				: WINDOW;
  E				: EVENT_RECORD;
  FINI				: BOOLEAN		:= FALSE;
  FAIT				: BOOLEAN		:= FALSE;
  RAPPORT			: STRING( 1 .. 80 )	:= ( others => ' ' );			--| CE QUI A ETE FAIT, OU A ECHOUE
  LONGUEUR			: NATURAL		:= 0;


  procedure NOTE ( S :STRING ) is
  begin
    if LONGUEUR + S'LENGTH <= RAPPORT'LAST then
      RAPPORT( LONGUEUR + 1 .. LONGUEUR + S'LENGTH ) := S;
      LONGUEUR := LONGUEUR + S'LENGTH;
    end if;
  end NOTE;


  procedure LIGNE ( V :SHORT; S :STRING ) is
  begin
    MOVE_TO( ( H=> 12, V=> V ) );
    DRAW_STRING( S );
  end LIGNE;


  procedure DESSINE is
  begin
    if not FAIT then
      LIGNE( 24, "Clic : d" & E_AIGU & "truire Vide, renommer Ancien" );
      LIGNE( 42, "en Renomme et y ranger Partant." );
    else
      LIGNE( 24, RAPPORT( 1 .. LONGUEUR ) );
      LIGNE( 60, "Clic : fin." );
    end if;
  end DESSINE;


  procedure CHANGE_LE_CATALOGUE is							--| CHAQUE OPERATION A SON TRAITE-EXCEPTION : UN
    RACINE			: FOLDER		:= ROOT_FOLDER( FIRST_VOLUME );		--| ECHEC EST NOTE, LES SUIVANTES SONT TENTEES
    VIDE			: FOLDER;
  begin
    begin
      VIDE := ACCESS_FOLDER( ":Vide", RACINE );
      CAT_DELETE( ":Note", VIDE );							--| UN DOSSIER SE DETRUIT VIDE
      CAT_DELETE( ":Vide", RACINE );
      NOTE( "Vide d" & E_AIGU & "truit. " );
    exception
      when others => NOTE( "Vide : " & E_AIGU & "chec. " );
    end;
    begin
      RENAME( ":Ancien", "Renomme", RACINE );
      NOTE( "Ancien renomm" & E_AIGU & ". " );
    exception
      when others => NOTE( "Ancien : " & E_AIGU & "chec. " );
    end;
    begin
      CAT_MOVE( ":Partant", RACINE, ACCESS_FOLDER( ":Renomme", RACINE ) );
      NOTE( "Partant rang" & E_AIGU & "." );
    exception
      when others => NOTE( "Partant : " & E_AIGU & "chec." );
    end;
    FLUSH_VOL( FIRST_VOLUME );
  end CHANGE_LE_CATALOGUE;


begin
  W := NEW_WINDOW( CADRE, "Dossiers", PROC_ID => DOCUMENT_NO_GROW );
  SET_PORT( PORT_OF( W ) );

  while not FINI loop
    GET_NEXT_EVENT( EVERY_EVENT, E );
    case E.WHAT is
    when UPDATE_EVENT =>
      if TO_WINDOW( E.MESSAGE ) = W then
        BEGIN_UPDATE( W );
        ERASE_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
        DESSINE;
        END_UPDATE( W );
      end if;
    when MOUSE_DOWN =>
      declare
        F			: WINDOW;
        LIEU			: WIN_ZONE;
      begin
        FIND_WINDOW( E.WHERE, F, LIEU );
        if F = W and LIEU = IN_CONTENT then
          if FAIT then
            FINI := TRUE;
          else
            CHANGE_LE_CATALOGUE;
            FAIT := TRUE;
            INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
          end if;
        end if;
      end;
    when STOP_EVENT =>
      FINI := TRUE;
    when others =>
      null;
    end case;
  end loop;

  DISPOSE_WINDOW( W );
end DOSSIERS;
