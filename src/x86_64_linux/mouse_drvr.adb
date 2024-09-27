with TEXT_IO; use TEXt_IO;

with SEQUENTIAL_IO;
with TYPES, KALINDA, GLOBALES, VIDEO_DRVR, ASM_CODE;
use  KALINDA;

--======================================================================================================================
												--| VERSION LINUX
		package body		MOUSE_DRVR		is

--======================================================================================================================
  use SYSTEM, TYPES;

  BOUTON_ETAIT_ENFONCE		: BOOLEAN			:= FALSE;					--| CONSERVE L'ETAT ANTERIEUR DU BOUTON
  MOUSE_LOC			: DRAW.POINT		:= (50,50);				--| CONSERVE LA POSITION DU CURSEUR DE SOURIS

  MOUSE_ACTIVE			: BOOLEAN	:= FALSE;
  type MOUSE_MSG			is record
				  BTNS	: BYTE;
				  X	: SBYTE;
				  Y	: SBYTE;
				end record;			 for MOUSE_MSG'SIZE use 3*STORAGE_UNIT;
  package MOUSE_MSG_IO		is new SEQUENTIAL_IO( MOUSE_MSG );
  use MOUSE_MSG_IO;

  MICE_DEV			: MOUSE_MSG_IO.FILE_TYPE;
  M				: MOUSE_MSG;



		------------
  task		MOUSE_LISTEN;
		------------
  task body	MOUSE_LISTEN is
    use DRAW, KALINDA.EVENTS;   
  begin
    MOUSE_MSG_IO.OPEN( MICE_DEV, IN_FILE, "/dev/input/mice" );

    loop
      MOUSE_MSG_IO.READ( MICE_DEV, M );

      if MOUSE_ACTIVE then

        if ( M.X /=0 or M.Y /= 0 ) then
	HIDE_CURSOR;										--| LE CACHER
	MOUSE_LOC := MOUSE_LOC + ( SHORT( M.X ), -SHORT( M.Y ) );						--| METTRE A JOUR LA POSITION DE SOURIS (ATTENTION DV EST POSITIF VERS LE HAUT)
	if MOUSE_LOC.H < 0 then MOUSE_LOC.H := 0; end if;							--| LIMITER A GAUCHE
	if MOUSE_LOC.H >= VIDEO_DRVR.SCREEN_WIDTH then							--| LIMITER A DROITE
	  MOUSE_LOC.H := VIDEO_DRVR.SCREEN_WIDTH - 1;
	end if;
	if MOUSE_LOC.V < 0 then MOUSE_LOC.V := 0; end if;							--| LIMITER EN HAUT
	if MOUSE_LOC.V >= VIDEO_DRVR.SCREEN_HEIGHT then							--| LIMITER EN BAS
	  MOUSE_LOC.V := VIDEO_DRVR.SCREEN_HEIGHT-1;
	end if;
	SHOW_CURSOR;										--| MONTER LE CURSEUR A SA NOUVELLE POSITION
	KALINDA.EVENTS.POST_EVENT( MOUSE_MOVE, VAL=> 0, MESSAGE=> null );					--| POSTER UN EVENEMENT DE DEPLACEMENT
        end if;


				TRAITE_BOUTON:

        declare
	BUTTON_STATE	: BOOLEAN		:= M.BTNS(0) or M.BTNS(1) or M.BTNS(2);				--| EXTRACTION DES BITS 0 A 2 (ETAT DES BOUTONS)
        begin
	if BUTTON_STATE then									--| LE BOUTON EST ENFONCE
	  if not BOUTON_ETAIT_ENFONCE then								--| ET NE L'ETAIT PAS DEJA

	    EVENTS.POST_EVENT( MOUSE_DOWN, VAL => 0, MESSAGE => null );					--| POSTER UN CLIC
	    BOUTON_ETAIT_ENFONCE := TRUE;								--| LE BOUTON EST ENFONCE
	  end if;
	else											--| LE BOUTON N'EST PAS ENFONCE
	  if BOUTON_ETAIT_ENFONCE then								--| IL L'ETAIT

	    EVENTS.POST_EVENT( MOUSE_UP, VAL => 0, MESSAGE=> null );					--| POSTER UNE REMONTEE
	    BOUTON_ETAIT_ENFONCE := FALSE;								--| LE BOUTON N'EST PLUS ENFONCE
	  end if;
	end if;
        end	TRAITE_BOUTON;


      end if;
      exit when not ASM_CODE.INTERRUPTIONS_ON and ASM_CODE.HALTED;
    end loop;

    MOUSE_MSG_IO.CLOSE( MICE_DEV );
  exception
    when CONSTRAINT_ERROR => put_line( "MOUSE DRVR PROBLEME CONSTRAINT ERROR" );
    when others=> PUT_LINE( "MOUSE DRVR PROBLEME" );

  end	MOUSE_LISTEN;
	------------


					----------
	procedure				MOUSE_OPEN			( PIL :DRIVER )

  is
    FLGS	: DRVR_FLAGS	:= DEVICES.GET_FLAGS( PIL );							--| LIRE LES INDICATEURS DU PILOTE
  begin
    MOUSE_ACTIVE := TRUE;

    FLGS( OPEN ) := TRUE;										--| INDIQUER L'OUVERTURE
    SET_FLAGS( OF_DRIVER => PIL, FLAGS => FLGS );								--| REMETTRE LES INDICATEURS MODIFIES
    MOUSE_PERIPHERAL := NEW_PERIPHERAL( PIL );								--| ALLOUER UN PERIPHERIQUE SOURIS
    DRAW.INIT_CURSOR;										--| INITALISER LE CURSEUR

  end	MOUSE_OPEN;


--______________________________________________________________________________________________________________________


					-----------
	procedure				MOUSE_CLOSE			( PIL :DRIVER )

  is
    FLGS	: DRVR_FLAGS	:= DEVICES.GET_FLAGS( PIL );							--| LIRE LES INDICATEURS DU PILOTE
  begin
    MOUSE_ACTIVE := FALSE;

    FLGS( OPEN ) := FALSE;										--| INDIQUER LA FERMETURE DU PILOTE
    SET_FLAGS( OF_DRIVER => PIL, FLAGS => FLGS );								--| REMETTRE LES INDICATEURS AVEC LA MODIFICATION

  end	MOUSE_CLOSE;
 

--______________________________________________________________________________________________________________________


					------------
	procedure				MOUSE_STATUS			( P 	:PERIPHERAL;
									  PARAM	:SYSTEM.ADDRESS )
  is

    PT	: DRAW.POINT;
	for PT use at PARAM;
  begin
    PT := MOUSE_LOC;

  end	MOUSE_STATUS;

--======================================================================================================================
end MOUSE_DRVR;