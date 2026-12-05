--        1         2         3         4         5         6         7         8         9         10        11        12
--
--	POSE_APPLI		POSE D'UNE APPLICATION OU D'UN DOCUMENT SUR UN VOLUME KALINDA, SANS BUREAU (DEMONSTRATEUR 4,
--				LOT 4B)
--
--	LANCE PAR scripts/pose_appli.sh. L'ENTREE STANDARD DONNE "I FA" (INSERTION DU VOLUME), PUIS :
--	  APPL, LE NOM DU FICHIER A CREER A LA RACINE, LE CHEMIN SUR L'HOTE DE LA BIBLIOTHEQUE DE L'APPLICATION, SON
--	  CREATEUR (4 LETTRES) ET SA TAILLE MEMOIRE EN KO. LE FICHIER EST DE TYPE APPL ; SA PARTIE DONNEES CONTIENT LE
--	  CHEMIN (C'EST CE QUE LIT LE SEGMENT LOADER), SA PARTIE RESSOURCES "#NOM" LA RESSOURCE DE TAILLE (SIZE -1) ;
--	  SUIVENT LE NOMBRE D'ICONES, PUIS POUR CHACUNE UN TYPE DE FICHIER (APPL POUR L'APPLICATION) ET 64 LIGNES DE 32
--	  CARACTERES 0/1, L'IMAGE PUIS LE MASQUE (scripts/icone_pbm.py) : ELLES DEVIENNENT LES 'ICON' 128.. ET LA LIASSE
--	  'BNDL' 128 DE LA PARTIE RESSOURCES, ET LE FICHIER EST MARQUE BUNDLE (LOT 4C) ;
--	OU :
--	  DOCU, LE NOM DU DOCUMENT, SON TYPE, SON CREATEUR ET UNE LIGNE DE TEXTE, SON CONTENU.
--	UN FICHIER DE MEME NOM (ET SA PARTIE RESSOURCES) EST REMPLACE.
--	APPL:DOSSIER OU DOCU:DOSSIER POSE LE FICHIER DANS CE DOSSIER DE LA RACINE, CREE S'IL MANQUE (LOT 5C : LES
--	ACCESSOIRES DE BUREAU SONT LES APPLICATIONS DU DOSSIER Accessoires).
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
  MODE				: STRING( 1 .. 64 );
  NOM, CHEMIN, CREATEUR, TAILLE	: STRING( 1 .. 200 );
  LM, LN, LC, LR, LT		: NATURAL;
  package TAILLES		is new MEMORY.HANDLES( SEGMENT_LOADER.SIZE_RES );
  package LIASSES		is new MEMORY.HANDLES( SEGMENT_LOADER.BNDL_RES );
  F				: FILE_TYPE;
  FI				: FINFO;
  ICONES			: NATURAL		:= 0;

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

  TEXT_IO.GET_LINE( MODE, LM );									--| APPL OU DOCU
  TEXT_IO.GET_LINE( NOM, LN );
  TEXT_IO.GET_LINE( CHEMIN, LC );									--| CHEMIN, OU TYPE DU DOCUMENT
  TEXT_IO.GET_LINE( CREATEUR, LR );
  TEXT_IO.GET_LINE( TAILLE, LT );									--| TAILLE EN KO, OU TEXTE DU DOCUMENT

  for I in 1 .. LM loop										--| APPL:DOSSIER OU DOCU:DOSSIER (LOT 5C) : LE FICHIER
    if MODE( I ) = ':' then									--| VA DANS CE DOSSIER DE LA RACINE, CREE S'IL MANQUE
      declare										--| (EX. Accessoires)
        DOSSIER		: constant STRING	:= MODE( I + 1 .. LM );
      begin
        begin
          RACINE := ACCESS_FOLDER( ":" & DOSSIER, RACINE );
        exception
          when others =>								--| PAS DE TEL DOSSIER
            CREATE( ":" & DOSSIER & ":", RACINE );
            RACINE := ACCESS_FOLDER( ":" & DOSSIER, RACINE );
            TEXT_IO.PUT_LINE( "DOSSIER " & DOSSIER & " CREE" );
        end;
        LM := I - 1;
      end;
      exit;
    end if;
  end loop;

  for PARTIE in 1 .. 2 loop									--| UN FICHIER DE MEME NOM, ET SA PARTIE
    declare											--| RESSOURCES, SONT REMPLACES
      R				: FOLDER		:= RACINE;
    begin
      if PARTIE = 1 then
        CAT_DELETE( ":" & NOM( 1 .. LN ), R );
      else
        CAT_DELETE( ":#" & NOM( 1 .. LN ), R );
      end if;
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;
    end;
  end loop;

  if MODE( 1 .. LM ) = "DOCU" then								--| UN DOCUMENT : SON TEXTE, SON TYPE, SON
    CREATE( ":" & NOM( 1 .. LN ), RACINE );							--| CREATEUR
    OPEN( F, OUT_FILE, ":" & NOM( 1 .. LN ), "", RACINE );
    for I in 1 .. LT loop
      ECRIT( F, TAILLE( I ) );
    end loop;
    ECRIT( F, ASCII.LF );
    CLOSE( F );
    GET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
    for I in 1 .. 4 loop
      if I <= LC then FI.FILETYPE( I ) := CHEMIN( I ); else FI.FILETYPE( I ) := ' '; end if;
      if I <= LR then FI.CREATOR( I ) := CREATEUR( I ); else FI.CREATOR( I ) := ' '; end if;
    end loop;
    SET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
    FLUSH_VOL( VOL );
    TEXT_IO.PUT_LINE( "POSE " & NOM( 1 .. LN ) & " -> document " & CHEMIN( 1 .. LC ) & " de " & CREATEUR( 1 .. LR ) );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    return;
  end if;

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

  declare											--| SA PARTIE RESSOURCES : LA RESSOURCE DE TAILLE
    KO				: constant LONG		:= LONG'VALUE( TAILLE( 1 .. LT ) );
    RF				: FILE_TYPE;
    H				: TAILLES.HDL		:= TAILLES.NEW_HANDLE;
  begin
    H.all.all.O := ( FLAGS => 0, PREFERRED_SIZE => KO * 1024, MINIMUM_SIZE => KO * 1024 );
    RESOURCES.CREATE_RES_FILE( NOM( 1 .. LN ), RACINE );
    RESOURCES.OPEN_RES_FILE( RF, NOM( 1 .. LN ), RACINE );
    RESOURCES.ADD_RESOURCE( TAILLES.TO_HDL( H ), SEGMENT_LOADER.SIZE_RES_TYPE, SEGMENT_LOADER.SIZE_RES_ID, "" );

    declare											--| SES ICONES ET SA LIASSE (LOT 4C)
      LIGNE			: STRING( 1 .. 200 );
      LL			: NATURAL;
      NB			: NATURAL;
      LIASSE			: constant LIASSES.HDL	:= LIASSES.NEW_HANDLE;
    begin
      TEXT_IO.GET_LINE( LIGNE, LL );
      NB := NATURAL'VALUE( LIGNE( 1 .. LL ) );
      if NB > SEGMENT_LOADER.MAX_FREFS then
        NB := SEGMENT_LOADER.MAX_FREFS;
      end if;
      LIASSE.all.all.O.SIGNATURE := FI.CREATOR;
      LIASSE.all.all.O.NB_FREFS  := SHORT( NB );
      for N in 1 .. NB loop
        TEXT_IO.GET_LINE( LIGNE, LL );							--| LE TYPE DE FICHIER DE L'ICONE
        for I in 1 .. 4 loop
          if I <= LL then
            LIASSE.all.all.O.FREFS( N ).F_TYPE( I ) := LIGNE( I );
          else
            LIASSE.all.all.O.FREFS( N ).F_TYPE( I ) := ' ';
          end if;
        end loop;
        LIASSE.all.all.O.FREFS( N ).ICON_ID := SHORT( 127 + N );
        declare
          IC			: constant TOOL_UTILS.ICON_HDL	:= TOOL_UTILS.ICNS.NEW_HANDLE;
        begin
          for PLAN in 1 .. 2 loop								--| L'IMAGE, PUIS LE MASQUE
            for L in SHORT range 0 .. TOOL_UTILS.COTE_ICONE - 1 loop
              TEXT_IO.GET_LINE( LIGNE, LL );
              for C in SHORT range 0 .. TOOL_UTILS.COTE_ICONE - 1 loop
                if PLAN = 1 then
                  IC.all.all.O.D( L, C )   := LIGNE( POSITIVE( C + 1 ) ) = '1';
                else
                  IC.all.all.O.MSK( L, C ) := LIGNE( POSITIVE( C + 1 ) ) = '1';
                end if;
              end loop;
            end loop;
          end loop;
          RESOURCES.ADD_RESOURCE( TOOL_UTILS.ICNS.TO_HDL( IC ), ( 'I', 'C', 'O', 'N' ), SHORT( 127 + N ), "" );
        end;
      end loop;
      if NB > 0 then
        RESOURCES.ADD_RESOURCE( LIASSES.TO_HDL( LIASSE ), SEGMENT_LOADER.BNDL_RES_TYPE, SEGMENT_LOADER.BNDL_RES_ID, "" );
        FI.FLAGS( BUNDLE ) := TRUE;								--| LE BUREAU L'ENREGISTRERA DANS LE Desktop DU
        FI.FLAGS( INITED ) := FALSE;								--| VOLUME
        SET_F_INFO( ":" & NOM( 1 .. LN ), RACINE, FI );
      end if;
      ICONES := NB;
    end;
    RESOURCES.CLOSE_RES_FILE( RF );
  end;
  FLUSH_VOL( VOL );

  TEXT_IO.PUT_LINE( "POSE " & NOM( 1 .. LN ) & " -> " & CHEMIN( 1 .. LC ) & ", " & TAILLE( 1 .. LT ) & " Ko,"
                    & NATURAL'IMAGE( ICONES ) & " icone(s)" );
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;

exception
  when others =>
    TEXT_IO.PUT_LINE( "ECHEC  EXCEPTION (VOIR LE MESSAGE QUI SUIT)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    raise;
end POSE_APPLI;
