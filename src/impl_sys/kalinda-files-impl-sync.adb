with TEXT_IO; use TEXT_IO;
with CALENDAR, UNCHECKED_CONVERSION;

separate( KALINDA.FILES.IMPL )
--======================================================================================================================

		package body			SYNC				is

--======================================================================================================================


				-------------
	procedure			SYNC_ALLOCATE			( FILE     :FILE_TYPE;
								  SIZE     :in out POSITIVE;
								  CONTIGUS :BOOLEAN := TRUE )
is												--| AJOUTER SIZE OCTETS AU FICHIER, PAR GROUPES DE FC.ALLOC BLOCS
  VO			: VOLS.OBJET		renames VCB( FILE.VOL ).HVOL.all.all;			--| D'ALLOCATION ("CLUMPS") ; EN SORTIE SIZE DONNE LES OCTETS
  FC			: FCB			renames VO.T( FILE.IDX );				--| ALLOUES (COMME Allocate). LA DERNIERE EXTENSION EST PROLONGEE
  DVI			: DSK_VOL_INFO		renames VCB( FILE.VOL ).DSK_INFO;			--| TANT QUE LE BLOC SUIVANT EST LIBRE ; SINON UNE EXTENSION EST
  subtype BMAP		is BLOKMAP( 1 .. DVI.INFO.NBOFALB );						--| OUVERTE AU PREMIER BLOC LIBRE, DANS LE TRIPLET COURANT OU UN
  ABM			: BMAP;			for ABM use at VO.E.AMAP;				--| NOUVEAU TRIPLET DE L'ARBRE DES EXTENSIONS. CONTIGUS N'EST
  OCTETS_ALB		: constant LONG		:= LONG( DVI.INFO.LOB_IN_ALB ) * LONG( TYPES.DISK_BLOC'LENGTH ); --| PAS EXPLOITE
  REQUIS		: LONG			:= ( LONG( SIZE ) + OCTETS_ALB - 1 ) / OCTETS_ALB;		--| BLOCS D'ALLOCATION DEMANDES (C'ETAIT OCTETS / CLUMP)
  ALLOUES		: LONG			:= 0;
  NB_FALB		: constant FALB_SIZ	:= FALB_SIZ( FC.PEOF / OCTETS_ALB );					--| BLOCS D'ALLOCATION DEJA AU FICHIER
  TRIPLET		: XTTRIPLE		:= FC.EXT;						--| LE TRIPLET QUI PORTE LA DERNIERE EXTENSION :
  DANS_FCB		: BOOLEAN		:= TRUE;							--| CELUI DU FCB, OU UN TRIPLET DE L'ARBRE DE CLE CLE,
  CLE			: XTKEY;									--| A CREER SI NOUVEAU
  NOUVEAU		: BOOLEAN		:= FALSE;
  IX			: IXT			:= IXT'FIRST;					--| DERNIERE EXTENSION NON VIDE DU TRIPLET (OU LA PREMIERE)

  procedure RANGE_TRIPLET is										--| REPORTER LE TRIPLET COURANT A SA PLACE
  begin
    if DANS_FCB then
      FC.EXT := TRIPLET;
    elsif NOUVEAU then
      XTTREES.BTADD   ( DVI.XTTREE, CLE, TRIPLET );
      NOUVEAU := FALSE;
    else
      XTTREES.BTMODIFY( DVI.XTTREE, CLE, TRIPLET );
    end if;
  end RANGE_TRIPLET;

begin
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;
  if FC.ALLOC > 1 then										--| ARRONDIR AU GROUPE
    REQUIS := ( REQUIS + LONG( FC.ALLOC ) - 1 ) / LONG( FC.ALLOC ) * LONG( FC.ALLOC );
  end if;

  declare												--| OU EST LA FIN DU FICHIER ?
    CUMUL		: FALB_SIZ		:= 0;
  begin
    for I in IXT loop
      CUMUL := CUMUL + TRIPLET( I ).SIZE;
    end loop;
    if CUMUL < NB_FALB then										--| AU-DELA DU TRIPLET DU FCB : LE DERNIER TRIPLET DU FICHIER
      DANS_FCB := FALSE;
      XTTREES.BTFIND( DVI.XTTREE, ( FC.DATAFORK, FC.IFIL, FALB'LAST ), CLE, TRIPLET );
      if CLE.DATAFORK /= FC.DATAFORK or CLE.IFIL /= FC.IFIL then
        raise IO_EXCEPTIONS.DEVICE_ERROR;								--| ARBRE DES EXTENSIONS INCOHERENT
      end if;
    end if;
  end;
  for I in IXT loop
    if TRIPLET( I ).SIZE > 0 then IX := I; end if;
  end loop;

  while ALLOUES < REQUIS loop
    declare
      B		: ALB_OFS		:= TRIPLET( IX ).STARTALB + ALB_SIZ( TRIPLET( IX ).SIZE );			--| BLOC QUI SUIT LA DERNIERE EXTENSION
    begin
      if TRIPLET( IX ).SIZE > 0 and then B <= ABM'LAST and then not ABM( B ) then				--| LIBRE : PROLONGER
        ABM( B ) := TRUE;
        TRIPLET( IX ).SIZE := TRIPLET( IX ).SIZE + 1;
      else											--| SINON NOUVELLE EXTENSION AU PREMIER BLOC LIBRE
        B := ABM'FIRST;
        while B <= ABM'LAST and then ABM( B ) loop
          B := B + 1;
        end loop;
        if B > ABM'LAST then
          RANGE_TRIPLET;
          FC.PEOF := FC.PEOF + ALLOUES * OCTETS_ALB;
          raise IO_EXCEPTIONS.USE_ERROR;								--| VOLUME PLEIN (dskFulErr)
        end if;
        if TRIPLET( IX ).SIZE > 0 then									--| EMPLACEMENT SUIVANT, LA PREMIERE EXTENSION RESTANT EN PLACE
          if IX < IXT'LAST then									--| ("STARTALB = 1" PASSAIT POUR UNE ABSENCE : LE CATALOGUE,
            IX := IX + 1;										--| QUI COMMENCE AU BLOC 1, PERDAIT SA PREMIERE EXTENSION)
          else											--| TRIPLET PLEIN : LE RANGER, EN OUVRIR UN DANS L'ARBRE
            RANGE_TRIPLET;
            if FC.IFIL = ID_ARBRE_EXTENSIONS then								--| L'ARBRE DES EXTENSIONS NE PEUT DEPASSER SON TRIPLET :
              FC.PEOF := FC.PEOF + ALLOUES * OCTETS_ALB;							--| SES BLOCS SUIVANTS SERAIENT DECRITS DANS LUI-MEME
              raise IO_EXCEPTIONS.USE_ERROR;
            end if;
            CLE      := ( FC.DATAFORK, FC.IFIL, FALB( NB_FALB + FALB_SIZ( ALLOUES ) + 1 ) );
            TRIPLET  := ( others=> ( 1, 0 ) );
            IX       := IXT'FIRST;
            DANS_FCB := FALSE;
            NOUVEAU  := TRUE;
          end if;
        end if;
        ABM( B ) := TRUE;										--| LE PREMIER BLOC DE L'EXTENSION EST MARQUE OCCUPE
        TRIPLET( IX ) := ( B, 1 );									--| (IL NE L'ETAIT PAS : DONNE A PLUSIEURS FICHIERS)
      end if;
    end;
    ALLOUES := ALLOUES + 1;
  end loop;

  RANGE_TRIPLET;
  FC.PEOF := FC.PEOF + ALLOUES * OCTETS_ALB;								--| NOUVELLE FIN PHYSIQUE
  DVI.INFO.NBOFFREEALB := DVI.INFO.NBOFFREEALB - ALB_SIZ( ALLOUES );						--| BLOCS LIBRES DU VOLUME (N'ETAIT PAS TENU)
  SIZE := POSITIVE( ALLOUES * OCTETS_ALB );

end	SYNC_ALLOCATE;
	-------------


				----------
	procedure			SYNC_FLUSH			( VOL :VOLUME )

is
  subtype BKM		is BLOKMAP( 1 .. VCB( VOL ).DSK_INFO.INFO.NBOFALB );
  procedure BLOKMAP_OUTPUT	is new DEVICES.OUTPUT( BKM );
begin
  CATTREES.BTFLUSH( VCB( VOL ).DSK_INFO.CATTREE );
  XTTREES.BTFLUSH ( VCB( VOL ).DSK_INFO.XTTREE );

declare
  ABM	: BKM; for ABM use at VCB(VOL).HVOL.all.all.E.AMAP;
begin
put_line( "SYNC_FLUSH nbofalb " & ALB_OFS'image( VCB( VOL ).DSK_INFO.INFO.NBOFALB ) );
put_line( "SYNC_FLUSH blokmap size " & natural'image( ABM'size ) );
put_line( "SYNC_FLUSH blokmap first " & ALB_OFS'image( ABM'first ) );
put_line( "SYNC_FLUSH blokmap last " & ALB_OFS'image( ABM'last ) );

--  BLOKMAP_OUTPUT  ( VCB( VOL ).HVOL.all.all.E.PERIPH, 4, VCB(VOL).HVOL.all.all.E.AMAP.all );
  BLOKMAP_OUTPUT  ( VCB( VOL ).HVOL.all.all.E.PERIPH, 4, ABM );

end;

end	SYNC_FLUSH;
	--------------------------------------------------------------------------------------------------------------


				-------
	procedure			FINDVOL				( VOL :VOLUME;
								  PREC :out VOLUME )
is
  V		: VOLUME		:= LISTE_DES_VOLUMES;
  P		: VOLUME		:= NO_VOLUME;
begin
  while (V /= NO_VOLUME) and then (V /= VOL) loop
    P := V;
    V := VCB( V ).NEXT;
  end loop;
  if V = NO_VOLUME then
    null; --RAISE VOLNOTFOUND;
  end if;
  PREC := P;
end	FINDVOL;
	--------------------------------------------------------------------------------------------------------------


				-----------
	procedure			OFFLINEBODY			( VOL :VOLUME )

is
begin
  SYNC_FLUSH      ( VOL );
  CATTREES.BTCLOSE( VCB( VOL ).DSK_INFO.CATTREE );
  XTTREES.BTCLOSE ( VCB( VOL ).DSK_INFO.XTTREE  );
  declare
    function TO_PTR		is new UNCHECKED_CONVERSION( ABLOKMAP, MEMORY.PTR );
  begin
--    DISPOS_PTR( TO_PTR ( VCB( VOL ).HVOL.all.all.E.AMAP ) );
    DISPOS_PTR( VCB( VOL ).HVOL.all.all.E.AMAP );
  end;
  VCB( VOL ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) := TRUE;

end	OFFLINEBODY;
	--------------------------------------------------------------------------------------------------------------


				------------
	procedure			SYNC_UNMOUNT			( VOL :VOLUME )

is
begin
  declare												--| LE VOLUME QUITTE TOUJOURS LA LISTE DES VOLUMES (HORS LIGNE,
    PREC	: VOLUME;											--| IL Y RESTAIT : UN VOLUME EJECTE PUIS DEMONTE ETAIT ENCORE
  begin												--| TROUVE PAR VOLNAMED ET MOUNT)
    FINDVOL ( VOL, PREC );
    if PREC /= NO_VOLUME then
      VCB( PREC ).NEXT := VCB( VOL ).NEXT;
    else
      LISTE_DES_VOLUMES := VCB( VOL ).NEXT;
    end if;
  end;
  if not VCB(VOL).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then							--| LA MISE HORS LIGNE N'EST FAITE QU'UNE FOIS
    OFFLINEBODY( VOL );
  end if;
  VCB(VOL).NEXT := FREE_VCB;
  FREE_VCB      := VOL;

end	SYNC_UNMOUNT;
	------------


				------------
	procedure			SYNC_OFFLINE			( VOL :VOLUME )
is
begin
  if not VCB( VOL ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then							--| UNE SEULE FOIS : LES ARBRES SONT FERMES ET LA CARTOGRAPHIE
    OFFLINEBODY( VOL );										--| RENDUE (DEUX FOIS, C'ETAIT UNE DOUBLE LIBERATION)
  end if;

end	SYNC_OFFLINE;
	------------


				----------
	procedure			SYNC_EJECT			( VOL :VOLUME )
is
begin
  SYNC_OFFLINE( VOL );
  DEVICES.CONTROL_DRIVER( VCB( VOL ).PERIPH, 7, NULL_ADDRESS );						--| EJECTER PAR LE PILOTE (csCode 7, COMME Eject D'INSIDE
												--| MACINTOSH) : LE LECTEUR EST LIBERE

end	SYNC_EJECT;
	----------


				-----------
	procedure			MAJ_VALENCE			( FOLD	 :FOLDER;
							  ECART	 :INTEGER )
is												--| AJUSTE LA VALENCE (NOMBRE D'ELEMENTS) DU DOSSIER FOLD
  DVI		: DSK_VOL_INFO		renames VCB( FOLD.VOL ).DSK_INFO;
  LIEN		: KTLEAF;
  CLETROUVEE	: KTKEY;
begin
  CATTREES.BTFIND( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> FOLD.ID), CLETROUVEE, LIEN );			--| LIEN REMONTANT : PARENT ET NOM DE FOLD
  declare
    CLE		: constant KTKEY	:= (KEY_TYPE=> DESK_REC, IOWNER=> LIEN.IUP_OWNER, NAM=> LIEN.NAM);
    BUREAU	: KTLEAF;
  begin
    CATTREES.BTFIND( DVI.CATTREE, CLE, CLETROUVEE, BUREAU );						--| ENREGISTREMENT BUREAU DE FOLD
    declare
      V		: INTEGER		:= INTEGER( BUREAU.DINFO.VALENCE ) + ECART;
    begin
      if V < 0 then V := 0; elsif V > 255 then V := 255; end if;						--| LA VALENCE EST UN UBYTE
      BUREAU.DINFO.VALENCE := UBYTE( V );
    end;
    CATTREES.BTMODIFY( DVI.CATTREE, CLE, BUREAU );
  end;

end	MAJ_VALENCE;
	-----------

				-----------
	procedure			SYNC_CREATE			( FOLD	 :FOLDER;
								  NAM	 :FILNAM;
								  ELT_TYPE :CAT_ELTTYPE )
is
  VOL		: constant VOLUME		:= FOLD.VOL;
  NOW		: CALENDAR.TIME		:= CALENDAR.CLOCK;
begin
  declare
    DVI		: DSK_VOL_INFO		renames VCB( FOLD.VOL ).DSK_INFO;
    VI		: VOL_INFO		renames DVI.INFO;
  begin


--put_line( "SYNC_CREATE nbofalb " & ALB_OFS'image( VCB( FOLD.VOL ).DSK_INFO.INFO.NBOFALB ) );
--put_line( "SYNC_CREATE blokmap size " & natural'image( VCB(FOLD.VOL).HVOL.all.all.E.AMAP.all'size ) );
--put_line( "SYNC_CREATE blokmap first " & ALB_OFS'image( VCB(FOLD.VOL).HVOL.all.all.E.AMAP.all'first ) );
--put_line( "SYNC_CREATE blokmap last " & ALB_OFS'image( VCB(FOLD.VOL).HVOL.all.all.E.AMAP.all'last ) );

    case ELT_TYPE is
    when FOLDER_ELT =>										--| CREATION D'UN DOSSIER
	CATTREES.BTADD(										--| AJOUTER UN ENREGISTREMENT BUREAU QUE L'ON INDEXE PAR FOLDER_ID ET NOM
                     T	=> DVI.CATTREE,
                     KEY	=> (									--| LA CLE
                     		KEY_TYPE	=> DESK_REC,						--| UN DESK REC
                     		IOWNER	=> FOLD.ID,						--| AVEC SON ID PARENT
                     		NAM	=> NAM							--| ET LE NOM DU DOSSIER
			   ),
                     DATA	=> (									--| LE DESK REC
				LTYPE	=> DESK_REC,
                     		DINFO	=> (
                     				FOLDER_ELT,					--| UN DOSSIER
                     				VALENCE		=> 0,
                     				CREATION_DATE	=> NOW,
                     				MODIF_DATE	=> NOW,
                     				ICON_LOCUS	=> (0,0),				--| DEFAUT
                     				ICON_ID		=> -32768,			--| IDEM
                     				AWAY_FROM		=> 1,
                     				FLAGS		=> (others=> FALSE),
                     				IFOL		=> FOL_ID(VI.IDLIBRE),
                     				OPEN_CHAIN	=> 0,				--| IDENTIFICATEUR DU REPERTOIRE SUIVANT A OUVRIR
                     				WIN		=> NO_WINDOW,			--| FENETRE DE L'ELEMENT S'IL EST OUVERT
                     				WIN_PORT_RECT	=> ( (0,0) , (0,0) ),		--| RECTANGLE DE LA FENETRE REPERTOIRE
                     				SCROLL_POS	=> (0,0)				--| POSITION DE DEROULEMENT DES ELEMENTS DE LA FENETRE
					   )
			   )
                     );
	CATTREES.BTADD(										--| AJOUTER UN ENREGISTREMENT FICHIER QUE L'ON INDEXE PAR FOLDER_ID ET FILE_ID
			T	=> DVI.CATTREE,
			KEY	=> (
				KEY_TYPE	=> UP_LNK,						--| UN LIEN DE REMONTEE
				IOWNER	=> FOL_ID(VI.IDLIBRE)					--| ID DU DOSSIER DONT CECI EST LA REMONTEE
                     		),
			DATA	=> (
				LTYPE	=> UP_LNK,						--| LE LIEN DE REMONTEE
				IUP_OWNER	=> FOLD.ID,						--| ID DU FOLDER PARENT (CONTENANT) DU DOSSIER ASSOCIE AU LIEN (PERMET LA REMONTEE)
				NAM	=> NAM							--| NOM DU FOLDER VERS LEQUEL LE LIEN REMONTANT REMONTE
                     		)
			);
          VI.NBOFFOLDERS := VI.NBOFFOLDERS + 1;								--| INCREMENTER LE NOMBRE DE DOSSIERS (POUR SYNC_DELETE)
            
    when FILE_ELT =>										--| CREATION D'UN FICHIER
                  CATTREES.BTADD(									--| AJOUTER UN ENREGISTREMENT BUREAU QUE L'ON INDEXE PAR FOLDER_ID ET NOM
                     T	=> DVI.CATTREE,
                     KEY	=> (									--| LA CLE
                     	KEY_TYPE	=> DESK_REC,							--| UN DESK REC
                     	IOWNER	=> FOLD.ID,							--| AVEC ID DE SON PARENT
                     	NAM	=> NAM								--| ET LE NOM DU FICHIER
                     	),
                     DATA=> (	LTYPE	=> DESK_REC,							--| LE DESK REC
                     	DINFO	=> (
                     		FILE_ELT,								--| UN FICHIER
                     		VALENCE	=> 0,
                     		CREATION_DATE	=> NOW,
                     		MODIF_DATE	=> NOW,
                     		ICON_LOCUS	=> (0,0),						--| DEFAUT
                     		ICON_ID		=> -32768,					--| IDEM
                     		AWAY_FROM	=> 1,
                     		FLAGS		=> (others=> FALSE),
                     		IFIL		=> VI.IDLIBRE,					--| ID DU FICHIER
                     		FILETYPE		=> "????",					--| DEFAUT
                     		CREATOR		=> "????"						--| DEFAUT
                     		)
                     	)
                     );

                  CATTREES.BTADD(									--| AJOUTER UN ENREGISTREMENT FICHIER QUE L'ON INDEXE PAR FOLDER_ID ET FILE_ID
                     T	=> DVI.CATTREE,
                     KEY	=> (									--| LA CLE
                     KEY_TYPE	=> FILE_REC,								--| UN FILE REC
                     	IOWNER	=> FOLD.ID,							--| AVEC ID DU PARENT
                     	IFIL	=> VI.IDLIBRE							--| ET ID DU FICHIER
                     	),
                     DATA	=> (
                     LTYPE	=> FILE_REC,								--| LE FILE REC
                     	DAT_LEOF	=> 0,								--| TOUTES LONGUEURS A 0
                     	DAT_PEOF	=> 0,
                     	RES_LEOF	=> 0,
                     	RES_PEOF	=> 0,
                     	ALLOC	=> VI.ALLOCATION,
                     	DAT_XTT	=> (others=>(1,0)),							--| TRIPLETS DE TAILLE NULLE
                     	RES_XTT	=> (others=>(1,0))
                     	)
                     );
               --  UPDATEVALENCE( DIR );
                  VI.NBOFFILES:= VI.NBOFFILES + 1;							--| INCREMENTER LE NOMBRE DE FICHIERS
            
    end case;
    MAJ_VALENCE( FOLD, +1 );										--| UN ELEMENT DE PLUS DANS LE DOSSIER (ETAIT "UPDATEVALENCE" EN COMMENTAIRE)
         
    VI.IDLIBRE    := FIL_ID( VI.IDLIBRE + 1 );								--| INCREMENTER L'IDLIBRE POUR LA PROCHAINE CREATION
    VI.MODIF_DATE := CALENDAR.CLOCK;									--| MAJ DE LA DATE DE MODIFICATION DU VOLUME
  end;
  SYNC_FLUSH( FOLD.VOL );										--| MAJ DU VOLUME

end	SYNC_CREATE;
	-----------


				-----------
	procedure			SYNC_RENAME			( FOLD	 :FOLDER;
							  NAM	 :FILNAM;
							  NOUVEAU :FILNAM )
is												--| LA CLE DE L'ENREGISTREMENT BUREAU CHANGE : SUPPRESSION PUIS AJOUT
  DVI		: DSK_VOL_INFO		renames VCB( FOLD.VOL ).DSK_INFO;
  ANCIENNE	: constant KTKEY	:= (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM);
  NOUVELLE	: constant KTKEY	:= (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NOUVEAU);
  BUREAU	: KTLEAF;
  CLETROUVEE	: KTKEY;
begin
  if NOUVELLE = ANCIENNE then										--| NOM INCHANGE
    return;
  end if;
  begin
    CATTREES.BTFIND( DVI.CATTREE, ANCIENNE, CLETROUVEE, BUREAU );						--| L'ELEMENT A RENOMMER
  exception
    when CATTREES.LEAFNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
  end;
  declare
    AUTRE	: KTLEAF;
  begin
    CATTREES.BTFIND( DVI.CATTREE, NOUVELLE, CLETROUVEE, AUTRE );						--| LE NOUVEAU NOM EST-IL DEJA PRIS ?
    raise IO_EXCEPTIONS.USE_ERROR;
  exception
    when CATTREES.LEAFNOTFOUND => null;
  end;
  CATTREES.BTDELETE( DVI.CATTREE, ANCIENNE );
  CATTREES.BTADD   ( DVI.CATTREE, NOUVELLE, BUREAU );							--| MEME ENREGISTREMENT BUREAU SOUS LA NOUVELLE CLE
  if BUREAU.DINFO.ELTYP = FOLDER_ELT then								--| LE LIEN REMONTANT D'UN DOSSIER PORTE SON NOM
    CATTREES.BTMODIFY( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> BUREAU.DINFO.IFOL),
			 (LTYPE=> UP_LNK, IUP_OWNER=> FOLD.ID, NAM=> NOUVEAU) );
    if BUREAU.DINFO.IFOL = 1 then									--| RACINE : C'EST AUSSI LE NOM DU VOLUME
      DVI.NOM := NOUVEAU;
    end if;
  end if;
  DVI.INFO.MODIF_DATE := CALENDAR.CLOCK;								--| MAJ DE LA DATE DE MODIFICATION DU VOLUME
  SYNC_FLUSH( FOLD.VOL );										--| MAJ DU VOLUME

end	SYNC_RENAME;
	-----------


				-------------
	procedure			SYNC_CAT_MOVE			( FOLD	 :FOLDER;			--| COMME CatMove : L'ELEMENT NAM DU DOSSIER FOLD PASSE DANS
							  NAM	 :FILNAM;				--| LE DOSSIER VERS, DU MEME VOLUME. NAME_ERROR SI L'ELEMENT
							  VERS	 :FOLDER )			--| N'EXISTE PAS ; USE_ERROR SI LE NOM EST DEJA PRIS DANS VERS,
is												--| POUR LA RACINE ET LA CORBEILLE, POUR UN DOSSIER QUE L'ON
  DVI		: DSK_VOL_INFO		renames VCB( FOLD.VOL ).DSK_INFO;				--| METTRAIT DANS LUI-MEME OU SA DESCENDANCE (badMovErr), ET
  ANCIENNE	: constant KTKEY	:= (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM);			--| POUR UN FICHIER OUVERT (fBsyErr)
  NOUVELLE	: constant KTKEY	:= (KEY_TYPE=> DESK_REC, IOWNER=> VERS.ID, NAM=> NAM);
  BUREAU	: KTLEAF;
  CLETROUVEE	: KTKEY;
begin
  if VERS.ID = FOLD.ID then										--| DEJA DANS LE DOSSIER DE DESTINATION
    return;
  end if;
  begin
    CATTREES.BTFIND( DVI.CATTREE, ANCIENNE, CLETROUVEE, BUREAU );
  exception
    when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
  end;
  declare
    AUTRE	: KTLEAF;
  begin
    CATTREES.BTFIND( DVI.CATTREE, NOUVELLE, CLETROUVEE, AUTRE );						--| LE NOM EST-IL DEJA PRIS DANS LA DESTINATION ?
    raise IO_EXCEPTIONS.USE_ERROR;
  exception
    when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => null;
  end;

  if BUREAU.DINFO.ELTYP = FOLDER_ELT then								--| DOSSIER : NI LA RACINE NI LA CORBEILLE, ET PAS DANS SA
    declare											--| PROPRE DESCENDANCE : ON REMONTE DE VERS A LA RACINE PAR
      IFOL	: constant FOL_ID	:= BUREAU.DINFO.IFOL;						--| LES LIENS REMONTANTS SANS RENCONTRER LE DOSSIER DEPLACE
      ID	: FOL_ID		:= VERS.ID;
      LIEN	: KTLEAF;
    begin
      if IFOL <= 2 then
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      loop
        if ID = IFOL then
          raise IO_EXCEPTIONS.USE_ERROR;
        end if;
        exit when ID <= 1;
        CATTREES.BTFIND( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> ID), CLETROUVEE, LIEN );
        ID := LIEN.IUP_OWNER;
      end loop;
      CATTREES.BTDELETE( DVI.CATTREE, ANCIENNE );
      CATTREES.BTADD   ( DVI.CATTREE, NOUVELLE, BUREAU );
      CATTREES.BTMODIFY( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> IFOL),					--| LE LIEN REMONTANT DESIGNE LE NOUVEAU PARENT
                         (LTYPE=> UP_LNK, IUP_OWNER=> VERS.ID, NAM=> NAM) );
    end;
  else												--| FICHIER : FERME, SES ENREGISTREMENTS BUREAU ET FICHIER
    declare											--| CHANGENT DE CLE (LA CLE PORTE LE DOSSIER PARENT) ; SES
      IFIL	: constant FIL_ID	:= BUREAU.DINFO.IFIL;						--| EXTENSIONS, INDEXEES PAR LE SEUL NUMERO DE FICHIER, RESTENT
      VT	: VOLS.TABLE_ELEMENTS	renames VCB( FOLD.VOL ).HVOL.all.all.T;
      F		: OFILE_NUMBER	:= VCB( FOLD.VOL ).HVOL.all.all.E.OPENFILES;
      FICHIER	: KTLEAF;
    begin
      while F /= 0 loop
        if VT( F ).IFIL = IFIL then
          raise IO_EXCEPTIONS.USE_ERROR;
        end if;
        F := VT( F ).NEXT;
      end loop;
      CATTREES.BTFIND  ( DVI.CATTREE, (KEY_TYPE=> FILE_REC, IOWNER=> FOLD.ID, IFIL=> IFIL), CLETROUVEE, FICHIER );
      CATTREES.BTDELETE( DVI.CATTREE, (KEY_TYPE=> FILE_REC, IOWNER=> FOLD.ID, IFIL=> IFIL) );
      CATTREES.BTADD   ( DVI.CATTREE, (KEY_TYPE=> FILE_REC, IOWNER=> VERS.ID, IFIL=> IFIL), FICHIER );
      CATTREES.BTDELETE( DVI.CATTREE, ANCIENNE );
      CATTREES.BTADD   ( DVI.CATTREE, NOUVELLE, BUREAU );
    end;
  end if;

  MAJ_VALENCE( FOLD, -1 );										--| UN ELEMENT DE MOINS A LA SOURCE,
  MAJ_VALENCE( VERS, +1 );										--| UN DE PLUS A LA DESTINATION
  DVI.INFO.MODIF_DATE := CALENDAR.CLOCK;								--| MAJ DE LA DATE DE MODIFICATION DU VOLUME
  SYNC_FLUSH( FOLD.VOL );										--| MAJ DU VOLUME

end	SYNC_CAT_MOVE;
	-------------


				---------
	procedure			SYNC_OPEN				( FILE	 :in out FILE_TYPE;
								  MODE	 :FILE_MODE;
								  NAME	 :STRING;
								  FORM	 :STRING;
								  FOLD	 :FOLDER;
								  NAM	 :FILNAM;
								  ELT_TYPE :CAT_ELTTYPE )
is
begin
  FILE := ALLOCENQUEUEFCB ( FOLD.VOL );
         
  declare
    VR			: VCB_REC	renames VCB(FOLD.VOL);
    CLETROUVEE		: KTKEY;
    KTL			: KTLEAF;
    IFIL			: FIL_ID;
  begin
         
    begin
      CATTREES.BTFIND(	T	=> VR.DSK_INFO.CATTREE,
			KEY	=> (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM),
			TROUVEE	=> CLETROUVEE,
			DATA	=> KTL
	         );
    exception
      when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND =>							--| ELEMENT ABSENT : RENDRE LE FCB PRIS PLUS HAUT (IL RESTAIT
        DEQUEUE_FREE_FCB( FILE );									--| OCCUPE A CHAQUE OUVERTURE MANQUEE)
        raise IO_EXCEPTIONS.NAME_ERROR;
    end;                  

    if KTL.DINFO.ELTYP /= FILE_ELT then									--| VERIFIER QUE LE NOM DESIGNE BIEN UN FICHIER SINON ERREUR
      DEQUEUE_FREE_FCB( FILE );
      raise IO_EXCEPTIONS.NAME_ERROR;
    end if;
            
    IFIL := KTL.DINFO.IFIL;
         
    CATTREES.BTFIND(	T	=> VR.DSK_INFO.CATTREE,						--| PUIS CHERCHER LE FILE REC
                        	KEY	=> (FILE_REC, FOLD.ID, IFIL),
                        	TROUVEE	=> CLETROUVEE,
                        	DATA	=> KTL
	         );
               
    declare
      DATAFORK		: BOOLEAN		:= not (NAM.S( 1 ) = '#');
      LEOF, PEOF		: LONG;
      XT			: XTTRIPLE;
      VO			: VOLS.OBJET	renames VR.HVOL.all.all;
      FC			: FCB		renames VO.T(FILE.IDX);
    begin
      if DATAFORK then										--| PARTIE DATA
        LEOF := KTL.DAT_LEOF;										--| PRENDRE LES FINS LOGIQUE, PHYSIQUE ET TRIPLET EXTENSIONS
        PEOF := KTL.DAT_PEOF;
        XT   := KTL.DAT_XTT;
      else											--| PARTIE RESOURCE
        LEOF := KTL.RES_LEOF;										--| PRENDRE LES FINS LOGIQUE, PHYSIQUE ET TRIPLET EXTENSIONS
        PEOF := KTL.RES_PEOF;
        XT   := KTL.RES_XTT;
      end if;
            
      FC := (											--| ALLOUER ET REMPLIR LE FCB
                        NEXT		=> VO.E.OPENFILES,							--| POUR LE CHAINAGE
                        VOL		=> FILE.VOL,							--| VOLUME SUPPORT
                        DATAFORK	=> DATAFORK,							--| NATURE DATA OU RESOURCE
                        IOWNER	=> FOLD.ID,							--| ID DU PARENT
                        IFIL		=> IFIL,								--| ID DE FICHIER
                        FLAGS		=> (others=> FALSE),						--| PAS DE CARACTERE SPECIAL
                        NAM		=> NAM,								--| LE NOM SIMPLE
                        LEOF		=> LEOF,								--| FIN LOGIQUE
                        PEOF		=> PEOF,								--| FIN PHYSIQUE
                        MARK		=> 0,								--| MARQUE AU DEBUT
                        ALLOC		=> VR.DSK_INFO.INFO.ALLOCATION,					--| REPORTER AU FICHIER LE CLUMP DU VOLUME
                        EXT		=> XT,								--| LE TRIPLET INITIAL D'EXTENSIONS
                        SHARED_STATUS	=> NO,
                        MODE		=> MODE,								--| MODE D'OUVERTURE ADA
                        NAME		=> TOOL_UTILS.NEW_STRING( NAME ),					--| NOM DE FICHIER COMPLET AVEC CHEMIN
                        FORM		=> TOOL_UTILS.NEW_STRING( FORM )					--| OPTIONS EVENTUELLES
                        );
      VO.E.OPENFILES := FILE.IDX;
    end;
  end;

end	SYNC_OPEN;
	---------


				----------
	procedure			SYNC_FLUSH			( FILE :FILE_TYPE )
is
begin
  CACHES.FLUSH( VCB( FILE.VOL ).HVOL.all.all.E.CACHE, FILE );

end	SYNC_FLUSH;
	----------


				----------
	procedure			SYNC_CLOSE			( FILE :in out FILE_TYPE )

is
begin
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;
         
  declare
    FC		: FCB		renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );
  begin
    SYNC_FLUSH( FILE );
    CACHES.OUBLIE( VCB( FILE.VOL ).HVOL.all.all.E.CACHE, FILE );						--| SES PAGES NE DOIVENT PAS SERVIR AU PROCHAIN FICHIER DE CE FCB

    declare
      KTL			: KTLEAF;
      CLETROUVEE		: KTKEY;
    begin
      CATTREES.BTFIND(	T	=> VCB( FILE.VOL ).DSK_INFO.CATTREE,					--| CHERCHER LE FILE REC
                        	KEY	=> ( FILE_REC, FC.IOWNER, FC.IFIL ),
                        	TROUVEE	=> CLETROUVEE,
                        	DATA	=> KTL
	         );

      if FC.DATAFORK then
        KTL.DAT_LEOF := FC.LEOF; KTL.DAT_PEOF := FC.PEOF; KTL.DAT_XTT := FC.EXT;
      else
        KTL.RES_LEOF := FC.LEOF; KTL.RES_PEOF := FC.PEOF; KTL.RES_XTT := FC.EXT;
      end if;
      KTL.ALLOC := FC.ALLOC;

      CATTREES.BTMODIFY(	T	=> VCB( FILE.VOL ).DSK_INFO.CATTREE,
			KEY	=> ( FILE_REC, FC.IOWNER, FC.IFIL ),
			DATA	=> KTL
		);
    end;
       
    declare
      VH		: VOL_HDR			renames VCB( FILE.VOL ).HVOL.all.all.E;
      VT		: VOLS.TABLE_ELEMENTS	renames VCB( FILE.VOL ).HVOL.all.all.T;
      F		: OFILE_NUMBER		:= VCB( FILE.VOL ).HVOL.all.all.E.OPENFILES;
      P		: OFILE_NUMBER		:= 0;
    begin
            
      while F /= 0 loop
        exit when F = FILE.IDX;
        P := F;
        F := VT( F ).NEXT;
      end loop;
               
      if P /= 0 then
        VT( P ).NEXT := VT( F ).NEXT;
      else
        VH.OPENFILES := VT( F ).NEXT;
      end if;
      DEQUEUE_FREE_FCB( FILE );
    end;
  end;
  FILE.VOL := 0;

end	SYNC_CLOSE;
	----------


				----------------
	procedure			LIBERE_EXTENSION			( VOL :VOLUME;
								  X   :XTREC )
is												--| RENDRE AU VOLUME LES BLOCS D'ALLOCATION D'UNE EXTENSION
  subtype BMAP		is BLOKMAP( 1 .. VCB( VOL ).DSK_INFO.INFO.NBOFALB );
  ABM			: BMAP;			for ABM use at VCB( VOL ).HVOL.all.all.E.AMAP;
begin
  if X.SIZE > 0 then										--| EXTENSION NON VIDE ( (1,0) MARQUE L'ABSENCE )
    for B in X.STARTALB .. X.STARTALB + ALB_SIZ( X.SIZE ) - 1 loop
      if B in ABM'RANGE then
        if ABM( B ) then
          ABM( B ) := FALSE;
          VCB( VOL ).DSK_INFO.INFO.NBOFFREEALB := VCB( VOL ).DSK_INFO.INFO.NBOFFREEALB + 1;			--| BLOCS LIBRES DU VOLUME
        end if;
      end if;
    end loop;
  end if;

end	LIBERE_EXTENSION;
	----------------


				----------------
	procedure			SUPPRIME_FICHIER			( FOLD   :FOLDER;
								  NAM    :FILNAM;
								  BUREAU :KTLEAF )
is												--| RETIRER UN FICHIER FERME : SES EXTENSIONS SONT RENDUES AU
  DVI			: DSK_VOL_INFO		renames VCB( FOLD.VOL ).DSK_INFO;			--| VOLUME, SES TRIPLETS D'EXTENSIONS SUPPRIMES, PUIS SES
  IFIL			: constant FIL_ID	:= BUREAU.DINFO.IFIL;					--| ENREGISTREMENTS BUREAU ET FICHIER
  CLE_FICHIER		: constant KTKEY	:= ( KEY_TYPE=> FILE_REC, IOWNER=> FOLD.ID, IFIL=> IFIL );
  FICHIER		: KTLEAF;
  CLETROUVEE		: KTKEY;
begin
  declare												--| UN FICHIER OUVERT NE SE DETRUIT PAS (COMME fBsyErr)
    VT			: VOLS.TABLE_ELEMENTS	renames VCB( FOLD.VOL ).HVOL.all.all.T;
    F			: OFILE_NUMBER		:= VCB( FOLD.VOL ).HVOL.all.all.E.OPENFILES;
  begin
    while F /= 0 loop
      if VT( F ).IFIL = IFIL then
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      F := VT( F ).NEXT;
    end loop;
  end;

  CATTREES.BTFIND( DVI.CATTREE, CLE_FICHIER, CLETROUVEE, FICHIER );						--| LES TROIS PREMIERES EXTENSIONS DE CHAQUE PARTIE
  for I in IXT loop
    LIBERE_EXTENSION( FOLD.VOL, FICHIER.DAT_XTT( I ) );
    LIBERE_EXTENSION( FOLD.VOL, FICHIER.RES_XTT( I ) );
  end loop;

  for DONNEES in BOOLEAN loop										--| LES SUIVANTES, PAR TRIPLETS DANS L'ARBRE DES EXTENSIONS :
    loop												--| LE DERNIER TRIPLET DE LA PARTIE, JUSQU'A EPUISEMENT
      declare
        TROUVEE		: XTKEY;
        XTT		: XTTRIPLE;
      begin
        XTTREES.BTFIND( DVI.XTTREE, ( DONNEES, IFIL, FALB'LAST ), TROUVEE, XTT );
        exit when TROUVEE.DATAFORK /= DONNEES or TROUVEE.IFIL /= IFIL;
        for I in IXT loop
          LIBERE_EXTENSION( FOLD.VOL, XTT( I ) );
        end loop;
        XTTREES.BTDELETE( DVI.XTTREE, TROUVEE );
      exception
        when XTTREES.LEAFNOTFOUND => exit;								--| (LA BOUCLE NE SUPPRIMAIT RIEN ET NE SORTAIT PAS)
      end;
    end loop;
  end loop;

  CATTREES.BTDELETE( DVI.CATTREE, ( KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM ) );
  CATTREES.BTDELETE( DVI.CATTREE, CLE_FICHIER );
  DVI.INFO.NBOFFILES := DVI.INFO.NBOFFILES - 1;								--| DECREMENTER LE NOMBRE DE FICHIERS

end	SUPPRIME_FICHIER;
	----------------


				-----------
	procedure			SYNC_DELETE			( FOLD     :FOLDER;
								  NAM      :FILNAM;
								  ELT_TYPE :CAT_ELTTYPE )
is												--| COMME HDelete : UN DOSSIER DOIT ETRE VIDE ET UN FICHIER
  DVI			: DSK_VOL_INFO		renames VCB( FOLD.VOL ).DSK_INFO;			--| FERME ; LA RACINE ET LA CORBEILLE NE SE DETRUISENT PAS.
  VI			: VOL_INFO		renames DVI.INFO;					--| USE_ERROR DANS CES CAS (fBsyErr), NAME_ERROR SI L'ELEMENT
  CLE			: constant KTKEY	:= ( KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM );		--| N'EXISTE PAS. LE TYPE EST CELUI DU CATALOGUE
  BUREAU		: KTLEAF;
  TROUVEE		: KTKEY;
begin
  begin
    CATTREES.BTFIND( DVI.CATTREE, CLE, TROUVEE, BUREAU );
  exception
    when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
  end;

  if BUREAU.DINFO.ELTYP = FOLDER_ELT then								--| DOSSIER
    declare
      IFOL		: constant FOL_ID	:= BUREAU.DINFO.IFOL;
      SUIVANTE		: KTKEY;
      CONTENU		: KTLEAF;
      VIDE		: BOOLEAN		:= TRUE;
    begin
      if IFOL <= 2 then										--| RACINE (1) ET CORBEILLE (2)
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      begin											--| PREMIER ENREGISTREMENT BUREAU DU DOSSIER, S'IL Y EN A UN
        CATTREES.BTNEXT( DVI.CATTREE, ( KEY_TYPE=> DESK_REC, IOWNER=> IFOL, NAM=> ( 0, ( others=> ' ' ) ) ),
                         SUIVANTE, CONTENU );
        VIDE := SUIVANTE.KEY_TYPE /= DESK_REC or else SUIVANTE.IOWNER /= IFOL;
      exception
        when CATTREES.LEAFNOTFOUND => null;
      end;
      if not VIDE then										--| DOSSIER NON VIDE
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      CATTREES.BTDELETE( DVI.CATTREE, CLE );
      CATTREES.BTDELETE( DVI.CATTREE, ( KEY_TYPE=> UP_LNK, IOWNER=> IFOL ) );					--| LE LIEN REMONTANT DU DOSSIER SUPPRIME (C'ETAIT CELUI
      VI.NBOFFOLDERS := VI.NBOFFOLDERS - 1;								--| DU PARENT, FOLD.ID)
    end;
  else												--| FICHIER
    SUPPRIME_FICHIER( FOLD, NAM, BUREAU );
  end if;

  MAJ_VALENCE( FOLD, -1 );										--| UN ELEMENT DE MOINS DANS LE DOSSIER PARENT
  VI.MODIF_DATE := CALENDAR.CLOCK;									--| MAJ DE LA DATE DE MODIFICATION DU VOLUME
  SYNC_FLUSH( FOLD.VOL );										--| MAJ DU VOLUME

end	SYNC_DELETE;
	-----------


				-----------
	procedure			SYNC_DELETE			( FILE :in out FILE_TYPE )
is												--| DETRUIRE UN FICHIER OUVERT : LE FERMER PUIS LE DETRUIRE
begin
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;
  declare
    FC			: FCB			renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );
    FOLD		: constant FOLDER	:= ( FILE.VOL, FC.IOWNER );						--| RELEVES AVANT LA FERMETURE, QUI REND LE FCB
    NAM			: FILNAM		:= FC.NAM;
  begin
    if NAM.LEN > 0 and then NAM.S( 1 ) = '#' then								--| PARTIE RESSOURCE OUVERTE SOUS "#NOM" : LE FICHIER EST NOM
      NAM.S( 1 .. 30 ) := NAM.S( 2 .. 31 );
      NAM.S( 31 )      := ' ';
      NAM.LEN          := NAM.LEN - 1;
    end if;
    SYNC_CLOSE ( FILE );										--| SANS REPRENDRE LE VERROU DU VOLUME (CLOSE LE REPRENAIT :
    SYNC_DELETE( FOLD, NAM, FILE_ELT );									--| BLOCAGE ; LE FCB ETAIT LU APRES SA LIBERATION)
  end;

end	SYNC_DELETE;
	-----------


				--------------
	procedure			SYNC_SET_INDEX			( FILE :FILE_TYPE;
								  TO :POSITIVE )
is
begin
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;
               
  declare  
    FC	: FCB	renames VCB(FILE.VOL).HVOL.all.all.T( FILE.IDX );
    SIZE	: POSITIVE;
  begin
    if LONG( TO ) > FC.LEOF then SIZE := POSITIVE( LONG( TO ) - FC.LEOF ); SYNC_ALLOCATE( FILE, SIZE ); end if;
    FC.MARK := LONG( TO );
  end;
end	SYNC_SET_INDEX;
	--------------


				----------
	procedure			SYNC_INPUT			( FILE :FILE_TYPE;
								  SIZE :POSITIVE;
								  A    :ADDRESS )
is
  FC			: FCB		renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );
  BLK			: FLOB		:= FLOB( FC.MARK / TYPES.STD_BLK_SIZE +1 );			--| PREMIER BLOC FICHIER CONCERNE
  OFFSET			: NATURAL		:= NATURAL( FC.MARK ) mod TYPES.STD_BLK_SIZE;			--| DECALAGE DANS CE BLOC FICHIER
  NB_BYTES		: NATURAL		:= SIZE / STORAGE_UNIT;					--| TAILLE DU TRANSFERT
  subtype BYTES		is UBYTE_ARRAY( 1 .. NB_BYTES );						--| EQUIVALENT DE LA DESTINATION
  type BYTES_PTR		is access BYTES;								--| ACCES A LA DESTINATION

  function  TO_BYTES_PTR	is new UNCHECKED_CONVERSION( ADDRESS, BYTES_PTR );				--| POUR ACCEDER AU ANYTHING COMME SUITE D'OCTETS
  BP			: BYTES_PTR		:= TO_BYTES_PTR( A );				--| EMPLACEMENT DE LA COPIE D'OCTETS
                  
  B			: TYPES.DISK_BLOC;								--| POUR AMENER CHAQUE BLOC FICHIER
  function  BLOC_INPUT	is new CACHES.INPUT ( TYPES.DISK_BLOC );					--| FONCTION DE LECTURE D'UN BLOC
  IDST			: NATURAL		:= 1;
  A_COPIER		: NATURAL;
  NEW_MARK		: NATURAL		:= NATURAL( FC.MARK ) + NB_BYTES;
                  
begin
  if NEW_MARK > NATURAL( FC.LEOF ) then raise IO_EXCEPTIONS.END_ERROR;
  end if;
                  
  while NB_BYTES > 0 loop										--| TANT QU'IL Y A DES OCTETS A COPIER
    A_COPIER   := TYPES.STD_BLK_SIZE - OFFSET;								--| RESTE A COPIER COMPTE TENU DU DECALAGE EN DEBUT DE BLOC
    if NB_BYTES < A_COPIER then									--| EN FIN IL PEUT RESTER MOINS ENCORE A COPIER
      A_COPIER := NB_BYTES;
    end if;
    B        := BLOC_INPUT( FILE, BLK );								--| LIRE LE BLOC
    BP.all( IDST .. IDST+A_COPIER-1 ) := B( 1+OFFSET .. OFFSET+A_COPIER );					--| COPIER SUR LA DESTINATION
    NB_BYTES := NB_BYTES - A_COPIER;									--| DIMINUER LE NOMBRE A TRANSFERER
    OFFSET   := 0;											--| SAUF PEUT ETRE AU DEBUT LE DECALAGE EST NUL
    IDST     := IDST + A_COPIER;									--| MONTER SUR LA DESTINATION
    BLK      := BLK + 1;										--| BLOC FICHIER SUIVANT
  end loop;
  FC.MARK    := LONG( NEW_MARK );									--| MONTER LA MARQUE (NB_BYTES, ARRIVE A ZERO, LA LAISSAIT EN PLACE :
												--| DEUX LECTURES SUCCESSIVES RELISAIENT LA MEME CHOSE)

end	SYNC_INPUT;
	----------


				-----------
	procedure			SYNC_OUTPUT			( FILE :FILE_TYPE;
								  SIZE :POSITIVE;
								  A    :ADDRESS )
is
  FC			: FCB			renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );
  BLK			: FLOB			:= FLOB( FC.MARK / TYPES.STD_BLK_SIZE +1 );		--| PREMIER BLOC FICHIER CONCERNE
  OFFSET			: NATURAL			:= NATURAL( FC.MARK ) mod TYPES.STD_BLK_SIZE;		--| DECALAGE DANS CE BLOC FICHIER
  NB_BYTES		: NATURAL			:= SIZE / STORAGE_UNIT;				--| TAILLE DU TRANSFERT
                  
  subtype BYTES		is UBYTE_ARRAY( 1 .. NB_BYTES );						--| EQUIVALENT DE LA DESTINATION
  type BYTES_PTR		is access BYTES;								--| ACCES A LA DESTINATION
  function  TO_BYTES_PTR	is new UNCHECKED_CONVERSION( ADDRESS, BYTES_PTR );				--| POUR ACCEDER AU ANYTHING COMME SUITE D'OCTETS
  BP			: BYTES_PTR		:= TO_BYTES_PTR( A );				--| EMPLACEMENT DE LA COPIE D'OCTETS
                  
  B			: TYPES.DISK_BLOC;								--| POUR AMENER CHAQUE BLOC FICHIER
  function  BLOC_INPUT 	is new CACHES.INPUT ( TYPES.DISK_BLOC );					--| FONCTION DE LECTURE D'UN BLOC
  procedure BLOC_OUTPUT	is new CACHES.OUTPUT( TYPES.DISK_BLOC );					--| FONCTION D'ECRITURE D'UN BLOC
                  
  ISRC			: NATURAL		:= 1;
  A_COPIER		: NATURAL;
  NEW_MARK		: NATURAL		:= NATURAL( FC.MARK ) + NB_BYTES;
begin
  if NEW_MARK > NATURAL( FC.LEOF ) then SYNC_SET_SIZE( FILE, NEW_MARK );
  end if;
                  
  while NB_BYTES > 0 loop										--| TANT QU'IL Y A DES OCTETS A COPIER
    A_COPIER := TYPES.STD_BLK_SIZE - OFFSET;								--| RESTE A COPIER COMPTE TENU DU DECALAGE EN DEBUT DE BLOC
    if NB_BYTES < A_COPIER then									--| EN FIN IL PEUT RESTER MOINS ENCORE A COPIER
      A_COPIER := NB_BYTES;
    end if;
    if A_COPIER < TYPES.STD_BLK_SIZE then								--| SI L'ON NE SORT PAS UN BLOC ENTIER
      B := BLOC_INPUT( FILE, BLK );									--| AMENER L'EXISTANT (POUR Y INSERER LES DONNEES)
    end if;
    B( 1+OFFSET .. OFFSET+A_COPIER ) := BP.all( ISRC .. ISRC+A_COPIER-1 );					--| COPIER DE LA SOURCE AU BLOC
    BLOC_OUTPUT( FILE, BLK, B );									--| ECRIRE LE BLOC
    NB_BYTES   := NB_BYTES - A_COPIER;									--| DIMINUER LE NOMBRE A TRANSFERER
    OFFSET     := 0;										--| SAUF PEUT ETRE AU DEBUT LE DECALAGE EST NUL
    ISRC       := ISRC + A_COPIER;									--| MONTER SUR LA SOURCE
    BLK        := BLK + 1;										--| BLOC FICHIER SUIVANT
  end loop;
  FC.MARK      := LONG( NEW_MARK );									--| MONTER LA MARQUE

end	SYNC_OUTPUT;
	-----------


				-------------
	procedure			SYNC_SET_SIZE			( FILE :FILE_TYPE;
								  LEOF :NATURAL )
is
begin
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;
            
  declare  
    FC			: FCB		renames VCB(FILE.VOL).HVOL.all.all.T( FILE.IDX );
    PASTEND		: INTEGER		:= LEOF - INTEGER( FC.PEOF );
  begin
    if PASTEND > 0 then										--| ACCROISSEMENT
      if LEOF > NATURAL( FC.PEOF ) then									--| SI LA FIN LOGIQUE PASSE LA FIN PHYSIQUE, AGRANDISSEMENT DU FICHIER
        SYNC_ALLOCATE( FILE, PASTEND, CONTIGUS=> TRUE );							--| ALLOUER POUR LE SUPPLEMENT
      end if;
    end if;
            
    FC.LEOF:= LONG( LEOF );										--| CHANGER LA FIN LOGIQUE
  end;

end	SYNC_SET_SIZE;
	-------------


				-----------------
	procedure			SYNC_GET_CAT_INFO			( FOLD	 :FOLDER;
								  NAM	 :FILNAM;
								  ELT_TYPE :CAT_ELTTYPE;
								  INDEX	 :NATURAL;
								  CI	 :out CATINFO )
is
  CL_1		: KTLEAF;
  CLETROUVEE	: KTKEY;
  F		: FOLDER		:= FOLD;								--| DOSSIER CONTENANT L'ELEMENT RENDU
  N		: FILNAM		:= NAM;								--| NOM DE L'ELEMENT RENDU
begin
  if INDEX > 0 then											--| ACCES INDEXE : FOLD ET NAM DESIGNENT LE DOSSIER EXPLORE
    CATTREES.BTFIND (	T		=> VCB(FOLD.VOL).DSK_INFO.CATTREE,
			KEY		=> (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM),
			TROUVEE	=> CLETROUVEE,
			DATA		=> CL_1
			);
    if CL_1.DINFO.ELTYP /= FOLDER_ELT then								--| SEUL UN DOSSIER A DES ELEMENTS
      raise IO_EXCEPTIONS.NAME_ERROR;
    end if;
    F := ( FOLD.VOL, CL_1.DINFO.IFOL );									--| LE DOSSIER EXPLORE
    declare
      CLE	: KTKEY	:= (KEY_TYPE=> DESK_REC, IOWNER=> F.ID, NAM=> (0, (others=> ' ')));				--| NOM VIDE : AVANT TOUT ELEMENT DU DOSSIER
    begin
      for I in 1 .. INDEX loop									--| LES ELEMENTS D'UN DOSSIER SONT CONTIGUS, CLASSES PAR NOM
        CATTREES.BTNEXT( VCB(F.VOL).DSK_INFO.CATTREE, CLE, CLETROUVEE, CL_1 );
        if CLETROUVEE.KEY_TYPE /= DESK_REC or else CLETROUVEE.IOWNER /= F.ID then
          raise IO_EXCEPTIONS.END_ERROR;								--| PLUS D'ELEMENT DANS CE DOSSIER
        end if;
        CLE := CLETROUVEE;
      end loop;
      N := CLE.NAM;											--| CL_1 CONTIENT L'ENREGISTREMENT BUREAU DE L'ELEMENT
    exception
      when CATTREES.LEAFNOTFOUND => raise IO_EXCEPTIONS.END_ERROR;						--| FIN DU CATALOGUE
    end;
  else
    CATTREES.BTFIND (	T		=> VCB(FOLD.VOL).DSK_INFO.CATTREE,				--| CHERCHER PAR NOM DE FICHIER LE DESK INFO
			KEY		=> (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM),
			TROUVEE	=> CLETROUVEE,
			DATA		=> CL_1
			);
  end if;

  if CL_1.DINFO.ELTYP = FILE_ELT then									--| LE KTLEAF DESKREC INDIQUE UN FICHIER
    declare
      CL_2	: KTLEAF;
    begin
      CATTREES.BTFIND (       T	=> VCB(F.VOL).DSK_INFO.CATTREE,					--| CHERCHER PAR L'ID FICHIER LE KTLEAF FILEREC
                              KEY	=> (KEY_TYPE=> FILE_REC, IOWNER=> F.ID, IFIL=> CL_1.DINFO.IFIL),
                              TROUVEE	=> CLETROUVEE,
                              DATA	=> CL_2
                              );
												--| PORTER LES INFORMATIONS DEMANDEES DANS LE CAT INFO
      CI := (	ELTTYPE		=> FILE_ELT,
		IPARENT		=> F.ID,
		NAME		=> N,
		FIL_ATTRIBS	=> CL_1.DINFO.FLAGS,
		ACCESSNB		=> 0,
		IFIL		=> CL_1.DINFO.IFIL,
		DAT_ALB1		=> CL_2.DAT_XTT ( 1 ).STARTALB,
		DAT_LOGLEN	=> CL_2.DAT_LEOF,
		DAT_PHYLEN	=> CL_2.DAT_PEOF,
		RES_ALB1		=> CL_2.RES_XTT ( 1 ).STARTALB,
		RES_LOGLEN	=> CL_2.RES_LEOF,
		RES_PHYLEN	=> CL_2.RES_PEOF,							--| LONGUEUR PHYSIQUE (ETAIT RES_LEOF)
		ALLOC		=> CL_2.ALLOC
	);
    end;

  else												--| LE DESK REC INDIQUE UN DOSSIER
    CI := (	ELTTYPE		=> FOLDER_ELT,							--| PORTER LES INFORMATIONS DEMANDEES
		IPARENT		=> F.ID,
		NAME		=> N,
		IFOL		=> CL_1.DINFO.IFOL,
		FOL_ATTRIBS	=> CL_1.DINFO.FLAGS,
		VALENCE		=> CL_1.DINFO.VALENCE
	);
  end if;

exception
  when CATTREES.LEAFNOTFOUND =>									--| ELEMENT OU DOSSIER ABSENT : NAME_ERROR (fnfErr) ;
    raise IO_EXCEPTIONS.NAME_ERROR;									--| L'EXCEPTION INTERNE DU B-ARBRE SORTAIT DE FILES

end	SYNC_GET_CAT_INFO;
	-----------------


				-----------------
	procedure			SYNC_SET_CAT_INFO			( FOLD	 :FOLDER;
								  NAM	 :FILNAM;
								  ELT_TYPE :CAT_ELTTYPE;
								  CI	 :CATINFO )
is
  CL_1		: KTLEAF;
  CLETROUVEE	: KTKEY;
begin
  CATTREES.BTFIND(	T	=> VCB(FOLD.VOL).DSK_INFO.CATTREE,
		KEY	=> (DESK_REC, FOLD.ID, NAM),
		TROUVEE	=> CLETROUVEE,
		DATA	=> CL_1
	);
                  
  if CI.ELTTYPE = FILE_ELT then
    declare
      CL_2	: KTLEAF;
    begin
      CATTREES.BTFIND (	T	=> VCB( FOLD.VOL ).DSK_INFO.CATTREE,
			KEY	=> (FILE_REC, FOLD.ID, CL_1.DINFO.IFIL),
			TROUVEE	=> CLETROUVEE,
			DATA	=> CL_2
	);
      CL_2.DAT_LEOF := CI.DAT_LOGLEN;
      CL_2.DAT_PEOF := CI.DAT_PHYLEN;	
      CL_2.RES_LEOF := CI.RES_LOGLEN;
      CL_2.RES_PEOF := CI.RES_PHYLEN;	
      CL_2.ALLOC    := CI.ALLOC;	
                        
      CATTREES.BTMODIFY (     T	=> VCB(FOLD.VOL).DSK_INFO.CATTREE,
                              KEY	=> (FILE_REC, FOLD.ID, CL_1.DINFO.IFIL),
                              DATA	=> CL_2
                              );
    end;
                     
  else												--| SET_CAT_INFO POUR UN DOSSIER
    CL_1.DINFO.IFOL    := CI.IFOL;
    CL_1.DINFO.FLAGS   := CI.FOL_ATTRIBS;
    CL_1.DINFO.VALENCE := CI.VALENCE;
                     
    CATTREES.BTMODIFY(	T	=> VCB(FOLD.VOL).DSK_INFO.CATTREE,
			KEY	=> (FILE_REC, FOLD.ID, CL_1.DINFO.IFIL),
			DATA	=> CL_1
		 );
  end if;
                  
end	SYNC_SET_CAT_INFO;
	-----------------


--======================================================================================================================
end	SYNC;
