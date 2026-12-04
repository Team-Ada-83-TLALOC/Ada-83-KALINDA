--        1         2         3         4         5         6         7         8         9         10        11        12
--
--	POSE_APPLI		POSE D'UNE APPLICATION SUR UN VOLUME KALINDA, SANS BUREAU (DEMONSTRATEUR 4)
--
--	LANCE PAR scripts/pose_appli.sh. L'ENTREE STANDARD DONNE "I FA" (INSERTION DU VOLUME), PUIS LE NOM DU FICHIER
--	A CREER A LA RACINE, LE CHEMIN SUR L'HOTE DE LA BIBLIOTHEQUE DE L'APPLICATION ET SON CREATEUR (4 LETTRES).
--	LE FICHIER EST DE TYPE APPL ; SA PARTIE DONNEES CONTIENT LE CHEMIN (C'EST CE QUE LIT LE LANCEUR). UN FICHIER DE
--	MEME NOM EST REMPLACE.
--
--	UN VOLUME ISSU DU FA.xz DU LOT 0 DOIT D'ABORD ETRE REPARE (scripts/repare_volume_lot0.py) : SA CARTE DONNAIT
--	LIBRE LE PREMIER BLOC DE Desktop, QUE LA POSE AURAIT ECRASE.

with TEXT_IO, IO_EXCEPTIONS;
with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR;
use  TYPES, KALINDA;

	procedure		POSE_APPLI		is

  use FILES, EVENTS;

  procedure ECRIT is new OUTPUT( CHARACTER );

  VOL				: VOLUME;
  RACINE			: FOLDER;
  NOM, CHEMIN, CREATEUR		: STRING( 1 .. 200 );
  LN, LC, LR			: NATURAL;
  F				: FILE_TYPE;
  FI				: FINFO;

begin
  ASM_CODE.ALIT;

  declare										--| OUVRIR LES PILOTES, COMME LE BUREAU
    NB_DRIVERS			: SHORT			:= RESOURCES.COUNT_RESOURCES( ('D','R','V','R') );
    DRVR			: DEVICES.DRIVER;
    RES_H			: MEMORY.HDL;
    ID				: SHORT;
    RTYP			: TYPES.RES_TYPE;
    NAME			: STRING( 1 .. 32 );
  begin
    for I in 1 .. NB_DRIVERS loop
      RES_H := RESOURCES.GET_IND_RESOURCE( ('D','R','V','R'), I );
      RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );
      DEVICES.OPEN_DRIVER( DRVR, ID );
    end loop;
  end;

  declare										--| ATTENDRE L'INSERTION DU VOLUME
    E				: EVENTS.EVENT_RECORD;
  begin
    loop
      EVENTS.GET_OS_EVENT( EVENTS.EVERY_EVENT, E );
      exit when E.WHAT = EVENTS.DISK_EVENT;
      delay 0.1;
    end loop;
  end;

  VOL    := MOUNT( FLOPPY_DRVR.FLOPPY_A );
  RACINE := ROOT_FOLDER( VOL );

  TEXT_IO.GET_LINE( NOM, LN );
  TEXT_IO.GET_LINE( CHEMIN, LC );
  TEXT_IO.GET_LINE( CREATEUR, LR );

  declare									--| UNE APPLICATION DE MEME NOM EST REMPLACEE
    R				: FOLDER		:= RACINE;
  begin
    CAT_DELETE( ":" & NOM( 1 .. LN ), R );
  exception
    when IO_EXCEPTIONS.NAME_ERROR => null;
  end;
  CREATE( ":" & NOM( 1 .. LN ), RACINE );
  OPEN( F, OUT_FILE, ":" & NOM( 1 .. LN ), "", RACINE );
  for I in 1 .. LC loop
    ECRIT( F, CHEMIN( I ) );
  end loop;
  ECRIT( F, ASCII.LF );
  CLOSE( F );

  GET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
  FI.FILETYPE := ( 'A', 'P', 'P', 'L' );
  for I in 1 .. 4 loop
    if I <= LR then FI.CREATOR( I ) := CREATEUR( I ); else FI.CREATOR( I ) := ' '; end if;
  end loop;
  SET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
  FLUSH_VOL( VOL );

  TEXT_IO.PUT_LINE( "POSE " & NOM( 1 .. LN ) & " -> " & CHEMIN( 1 .. LC ) );
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;

exception
  when others =>
    TEXT_IO.PUT_LINE( "ECHEC  EXCEPTION (VOIR LE MESSAGE QUI SUIT)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    raise;
end POSE_APPLI;
