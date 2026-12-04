--	1	2	3	4	5	6	7	8	9	10	11	12
--
--	COPIE_FICHIERS		CORPS : COPIE PAR BLOCS DE 512 OCTETS, PUIS OCTET PAR OCTET POUR LA FIN DE CHAQUE PARTIE.

with IO_EXCEPTIONS;
with TYPES, KALINDA;
use  TYPES, KALINDA.FILES;

		package body		COPIE_FICHIERS			is

  procedure LIT_BLOC		is new FILES.INPUT ( TYPES.DISK_BLOC );
  procedure ECRIT_BLOC	is new FILES.OUTPUT( TYPES.DISK_BLOC );
  procedure LIT_OCTET		is new FILES.INPUT ( TYPES.UBYTE );
  procedure ECRIT_OCTET	is new FILES.OUTPUT( TYPES.UBYTE );


	-------------
	procedure			COPIE_PARTIE		( SOURCE :STRING; DE :FOLDER;			--| RECOPIER UNE PARTIE (DONNEES "NOM", RESSOURCES "#NOM")
							  CIBLE  :STRING; VERS :FOLDER )		--| D'UN FICHIER DANS LA MEME PARTIE D'UN FICHIER EXISTANT
	-------------
is
  S, D		: FILE_TYPE;
  N		: NATURAL;
  B		: TYPES.DISK_BLOC;
  O		: TYPES.UBYTE;
begin
  OPEN( S, IN_FILE, SOURCE, "", DE );
  N := SIZE( S );
  if N > 0 then
    OPEN( D, INOUT_FILE, CIBLE, "", VERS );
    SET_SIZE( D, N );										--| RESERVER LA PLACE EN UNE FOIS
    for I in 1 .. N / TYPES.STD_BLK_SIZE loop
      LIT_BLOC  ( S, B );
      ECRIT_BLOC( D, B );
    end loop;
    for I in 1 .. N mod TYPES.STD_BLK_SIZE loop							--| LA FIN, OCTET PAR OCTET
      LIT_OCTET  ( S, O );
      ECRIT_OCTET( D, O );
    end loop;
    CLOSE( D );
  end if;
  CLOSE( S );
exception
  when others =>										--| NE PAS LAISSER DE FICHIER OUVERT
    if IS_OPEN( D ) then CLOSE( D ); end if;
    if IS_OPEN( S ) then CLOSE( S ); end if;
    raise;
end	COPIE_PARTIE;
	-------------


	-------------
	procedure			REPORTE_INFO		( NOM :STRING; DE :FOLDER;			--| L'INFORMATION BUREAU DE LA SOURCE SUR LA COPIE : ICONE,
							  NOUVEAU :STRING; VERS :FOLDER )		--| LIEU, INDICATEURS, DATES, TYPE ET CREATEUR, FENETRE. LES
	-------------											--| IDENTIFICATEURS ET LA VALENCE DE LA COPIE SONT GARDES
is													--| (SET_F_INFO ECRIT LE FINFO ENTIER)
  FS, FD		: FINFO;
begin
  GET_F_INFO( ":" & NOM, DE, FS );
  GET_F_INFO( ":" & NOUVEAU, VERS, FD );
  FD.ICON_LOCUS		:= FS.ICON_LOCUS;
  FD.ICON_ID		:= FS.ICON_ID;
  FD.FLAGS		:= FS.FLAGS;
  FD.FLAGS( OPENED )	:= FALSE;									--| LA COPIE N'EST NI OUVERTE NI SELECTIONNEE
  FD.FLAGS( SELECTED )	:= FALSE;
  FD.FLAGS( MOUSE_IS_OVER ) := FALSE;
  FD.FLAGS( INITED )	:= FALSE;									--| UNE APPLICATION COPIEE EST A ENREGISTRER DANS LE
												--| Desktop DE SON VOLUME (LOT 4C)
  FD.CREATION_DATE	:= FS.CREATION_DATE;								--| COMME LE FINDER : LES DATES SUIVENT LA COPIE
  FD.MODIF_DATE		:= FS.MODIF_DATE;
  case FS.ELTYP is
    when FILE_ELT =>
      FD.FILETYPE	:= FS.FILETYPE;
      FD.CREATOR	:= FS.CREATOR;
    when FOLDER_ELT =>
      FD.WIN_PORT_RECT	:= FS.WIN_PORT_RECT;
      FD.SCROLL_POS	:= FS.SCROLL_POS;
  end case;
  SET_F_INFO( ":" & NOUVEAU, VERS, FD );
end	REPORTE_INFO;
	-------------


	-------------
	procedure			COPIE_ELEMENT		( NOM :STRING; DE :FOLDER;			--| COPIER UN ELEMENT DU CATALOGUE : UN FICHIER (LA PARTIE
							  NOUVEAU :STRING; VERS :FOLDER )		--| QUE DESIGNE SON NOM : DONNEES "NOM", RESSOURCES "#NOM"),
	-------------											--| OU UN DOSSIER AVEC TOUT SON CONTENU, ELEMENT PAR ELEMENT
is
  CI		: CATINFO	:= GET_CAT_INFO( ":" & NOM, DE );						--| NAME_ERROR SI LA SOURCE N'EXISTE PAS
begin
  if CI.ELTTYPE = FOLDER_ELT then
    if CI.IFOL <= 2 then										--| NI LA RACINE NI LA CORBEILLE
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    CREATE( ":" & NOUVEAU & ":", VERS );								--| USE_ERROR SI LE NOM EST PRIS
    declare
      SRC	: constant FOLDER	:= ACCESS_FOLDER( ":" & NOM, DE );
      DST	: constant FOLDER	:= ACCESS_FOLDER( ":" & NOUVEAU, VERS );
      I		: POSITIVE		:= 1;
    begin
      loop												--| LE CONTENU, SOUS LES MEMES NOMS (LES PARTIES RESSOURCES
        declare											--| "#NOM" SONT DES ELEMENTS COMME LES AUTRES)
          C	: CATINFO;
        begin
          begin
            C := GET_CAT_INFO( ":", SRC, I );
          exception
            when IO_EXCEPTIONS.END_ERROR => exit;
          end;
          declare
            N	: constant STRING	:= C.NAME.S( 1 .. NATURAL( C.NAME.LEN ) );
          begin
            COPIE_ELEMENT( N, SRC, N, DST );
          end;
        end;
        I := I + 1;
      end loop;
    end;
  else
    CREATE( ":" & NOUVEAU, VERS );									--| USE_ERROR SI LE NOM EST PRIS
    begin
      COPIE_PARTIE( ":" & NOM, DE, ":" & NOUVEAU, VERS );
    exception
      when others =>										--| COPIE INCOMPLETE (VOLUME PLEIN ...) :
        declare											--| LA RETIRER
          V	: FOLDER	:= VERS;
        begin
          CAT_DELETE( ":" & NOUVEAU, V );
        end;
        raise;
    end;
  end if;
  REPORTE_INFO( NOM, DE, NOUVEAU, VERS );
end	COPIE_ELEMENT;
	-------------


	-----
	procedure			COPIE			( NOM :STRING; DE :FOLDER;			--| L'ELEMENT, PUIS, POUR UN FICHIER, SA PARTIE RESSOURCES
							  NOUVEAU :STRING; VERS :FOLDER )		--| "#NOM" SI ELLE EXISTE (DANS KALINDA C'EST UN ELEMENT DU
	-----												--| CATALOGUE A PART, COMME LE "#Desktop" DU BUREAU)
is
begin
  COPIE_ELEMENT( NOM, DE, NOUVEAU, VERS );
  if GET_CAT_INFO( ":" & NOM, DE ).ELTTYPE = FILE_ELT
     and then NOM( NOM'FIRST ) /= '#' then
    declare
      CI	: CATINFO;
    begin
      CI := GET_CAT_INFO( ":#" & NOM, DE );
      COPIE_ELEMENT( "#" & NOM, DE, "#" & NOUVEAU, VERS );
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;							--| PAS DE PARTIE RESSOURCES
    end;
  end if;
end	COPIE;
	-----

end			COPIE_FICHIERS;
