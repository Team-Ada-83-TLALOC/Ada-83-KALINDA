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
      if TRIPLET( IXT'FIRST ).SIZE > 0 then								--| LOT 6H : PAS DE TRIPLET VIDE DANS L'ARBRE
        XTTREES.BTADD ( DVI.XTTREE, CLE, TRIPLET );
      end if;
      NOUVEAU := FALSE;
    else
      XTTREES.BTMODIFY( DVI.XTTREE, CLE, TRIPLET );
    end if;
  end RANGE_TRIPLET;

  procedure ABANDON is										--| LOT 6H : PLUS DE PLACE EN COURS DE ROUTE (L'ARBRE DES
  begin												--| EXTENSIONS A PRIS LES DERNIERS BLOCS, OU NE PEUT PLUS
    FC.PEOF := FC.PEOF + ALLOUES * OCTETS_ALB;								--| GRANDIR) : CE QUI EST ALLOUE RESTE AU FICHIER, TOUT EST
    if ALLOUES > 0 then										--| COHERENT, ET USE_ERROR (dskFulErr)
      FC.FLAGS( FILECHANGED ) := TRUE;
      PARTAGE( FILE );
    end if;
    raise IO_EXCEPTIONS.USE_ERROR;
  end ABANDON;

begin
  if FC.ALLOC > 1 then										--| ARRONDIR AU GROUPE
    REQUIS := ( REQUIS + LONG( FC.ALLOC ) - 1 ) / LONG( FC.ALLOC ) * LONG( FC.ALLOC );
  end if;
  if REQUIS > LONG( DVI.INFO.NBOFFREEALB ) then								--| LOT 6H : PAS ASSEZ DE BLOCS LIBRES POUR DES GROUPES ENTIERS :
    REQUIS := ( LONG( SIZE ) + OCTETS_ALB - 1 ) / OCTETS_ALB;						--| LE STRICT NECESSAIRE ; PAS ASSEZ POUR LUI : USE_ERROR SANS
    if REQUIS > LONG( DVI.INFO.NBOFFREEALB ) then								--| RIEN ALLOUER (L'ALLOCATION S'ARRETAIT EN ROUTE, LES BLOCS
      raise IO_EXCEPTIONS.USE_ERROR;									--| PRIS N'ETANT PAS RETIRES DU COMPTE DES BLOCS LIBRES)
    end if;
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
        TRIPLET( IX ).SIZE := TRIPLET( IX ).SIZE + 1;
      else											--| SINON NOUVELLE EXTENSION AU PREMIER BLOC LIBRE
        if TRIPLET( IX ).SIZE > 0 then									--| EMPLACEMENT SUIVANT, LA PREMIERE EXTENSION RESTANT EN TETE
          if IX < IXT'LAST then									--| ("STARTALB = 1" PASSAIT POUR UNE ABSENCE : LE CATALOGUE,
            IX := IX + 1;										--| QUI COMMENCE AU BLOC 1, PERDAIT SA PREMIERE EXTENSION)
          else											--| TRIPLET PLEIN : LE RANGER, EN OUVRIR UN DANS L'ARBRE
            RANGE_TRIPLET;
            if FC.IFIL = ID_ARBRE_EXTENSIONS then								--| L'ARBRE DES EXTENSIONS NE PEUT DEPASSER SON TRIPLET :
              ABANDON;										--| SES BLOCS SUIVANTS SERAIENT DECRITS DANS LUI-MEME
            end if;
            begin											--| LOT 6H : LE NOEUD QUE POURRA DEMANDER LE NOUVEAU TRIPLET EST
              XTTREES.BTRESERVE( DVI.XTTREE, 1 );								--| RESERVE AVANT DE CHOISIR LE BLOC (L'ARBRE PEUT GRANDIR ICI,
            exception										--| PAS AU MILIEU D'UNE INSERTION)
              when IO_EXCEPTIONS.USE_ERROR => ABANDON;
            end;
            CLE      := ( FC.DATAFORK, FC.IFIL, FALB( NB_FALB + FALB_SIZ( ALLOUES ) + 1 ) );
            TRIPLET  := ( others=> ( 1, 0 ) );
            IX       := IXT'FIRST;
            DANS_FCB := FALSE;
            NOUVEAU  := TRUE;
          end if;
        end if;
        B := ABM'FIRST;
        while B <= ABM'LAST and then ABM( B ) loop
          B := B + 1;
        end loop;
        if B > ABM'LAST then
          RANGE_TRIPLET;
          ABANDON;											--| VOLUME PLEIN (dskFulErr)
        end if;
        TRIPLET( IX ) := ( B, 1 );
      end if;
      ABM( B ) := TRUE;										--| LE BLOC EST MARQUE OCCUPE ET RETIRE DU COMPTE DES BLOCS
      DVI.INFO.NBOFFREEALB := DVI.INFO.NBOFFREEALB - 1;							--| LIBRES (LOT 6H : UN A UN, LE COMPTE RESTE JUSTE SI L'ON
    end;												--| S'ARRETE EN ROUTE)
    ALLOUES := ALLOUES + 1;
  end loop;

  RANGE_TRIPLET;
  FC.PEOF := FC.PEOF + ALLOUES * OCTETS_ALB;								--| NOUVELLE FIN PHYSIQUE
  FC.FLAGS( FILECHANGED ) := TRUE;									--| LOT 6H : A REPORTER AU CATALOGUE, ET CONNU DES AUTRES CHEMINS
  PARTAGE( FILE );											--| D'ACCES DU FICHIER
  SIZE := POSITIVE( ALLOUES * OCTETS_ALB );

end	SYNC_ALLOCATE;
	-------------


                                        --------------------
          procedure			REPORTE_AU_CATALOGUE		( FILE :FILE_TYPE )
is												--| LOT 6H : LES FINS ET LES EXTENSIONS D'UN FICHIER OUVERT ET
  VT			: VOLS.TABLE_ELEMENTS	renames VCB( FILE.VOL ).HVOL.all.all.T;			--| MODIFIE PASSENT A SON ENREGISTREMENT FICHIER, ET SA DATE DE
  FC			: FCB			renames VT( FILE.IDX );				--| MODIFICATION A SON ENREGISTREMENT BUREAU. C'ETAIT LE SEUL
  DVI			: DSK_VOL_INFO		renames VCB( FILE.VOL ).DSK_INFO;			--| FAIT DE CLOSE : UN ARRET AVEC UN FICHIER OUVERT PERDAIT SES
  CLE			: constant KTKEY	:= ( FILE_REC, FC.IOWNER, FC.IFIL );				--| BLOCS, MARQUES OCCUPES ET ABSENTS DU CATALOGUE
  KTL			: KTLEAF;
  CLETROUVEE		: KTKEY;
  F			: OFILE_NUMBER	:= VCB( FILE.VOL ).HVOL.all.all.E.OPENFILES;
begin
  if not FC.FLAGS( FILECHANGED ) then
    return;
  end if;
  CATTREES.BTFIND( DVI.CATTREE, CLE, CLETROUVEE, KTL );
  if FC.DATAFORK then
    KTL.DAT_LEOF := FC.LEOF; KTL.DAT_PEOF := FC.PEOF; KTL.DAT_XTT := FC.EXT;
  else
    KTL.RES_LEOF := FC.LEOF; KTL.RES_PEOF := FC.PEOF; KTL.RES_XTT := FC.EXT;
  end if;
  KTL.ALLOC := FC.ALLOC;
  CATTREES.BTMODIFY( DVI.CATTREE, CLE, KTL );
  declare
    CLE_BUREAU		: constant KTKEY	:= ( DESK_REC, FC.IOWNER, FC.NAM );
    BUREAU		: KTLEAF;
  begin
    CATTREES.BTFIND( DVI.CATTREE, CLE_BUREAU, CLETROUVEE, BUREAU );
    BUREAU.DINFO.MODIF_DATE := CALENDAR.CLOCK;
    CATTREES.BTMODIFY( DVI.CATTREE, CLE_BUREAU, BUREAU );
  end;
  DVI.INFO.MODIF_DATE := CALENDAR.CLOCK;
  while F /= 0 loop											--| REPORTE POUR TOUS SES CHEMINS D'ACCES
    if VT( F ).IFIL = FC.IFIL then
      VT( F ).FLAGS( FILECHANGED ) := FALSE;
    end if;
    F := VT( F ).NEXT;
  end loop;
exception
  when CATTREES.LEAFNOTFOUND =>									--| LE FICHIER OUVERT N'EST PLUS AU CATALOGUE
    raise IO_EXCEPTIONS.DEVICE_ERROR;

end	REPORTE_AU_CATALOGUE;
          --------------------
				----------
	procedure			SYNC_FLUSH			( VOL :VOLUME )

is												--| LOT 6H : D'ABORD LE CATALOGUE DES FICHIERS OUVERTS, PUIS
  subtype BKM		is BLOKMAP( 1 .. VCB( VOL ).DSK_INFO.INFO.NBOFALB );				--| TOUTES LES PAGES MODIFIEES (CELLES DES FICHIERS OUVERTS
  procedure BLOKMAP_OUTPUT	is new DEVICES.OUTPUT( BKM );							--| N'ETAIENT PAS ECRITES), L'ENREGISTREMENT DE VOLUME ET LA
  VO			: VOLS.OBJET		renames VCB( VOL ).HVOL.all.all;			--| CARTE : LE DISQUE EST ALORS COHERENT
  F			: OFILE_NUMBER		:= VO.E.OPENFILES;
begin
  while F /= 0 loop
    if VO.T( F ).IFIL > ID_ARBRE_CATALOGUE then								--| PAS LES DEUX ARBRES, DONT L'EMPLACEMENT EST AVEC LE VOLUME
      REPORTE_AU_CATALOGUE( ( VOL, F ) );
    end if;
    F := VO.T( F ).NEXT;
  end loop;
  CACHES.FLUSH( VO.E.CACHE );
  DSK_VOL_INFO_OUTPUT( VO.E.PERIPH, 3, VCB( VOL ).DSK_INFO );
  declare
    ABM	: BKM; for ABM use at VO.E.AMAP;
  begin
    BLOKMAP_OUTPUT( VO.E.PERIPH, 4, ABM );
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
  CACHES.DESTROY( VCB( VOL ).HVOL.all.all.E.CACHE );							--| LOT 6H : LE CACHE (67 KO) ET LA TABLE DES BLOCS DE CONTROLE
  VOLS.DISPOS_HANDLE( VCB( VOL ).HVOL );								--| SONT RENDUS (ILS RESTAIENT ALLOUES A CHAQUE DEMONTAGE) ; LA
  VCB( VOL ).HVOL := null;										--| POIGNEE NULLE DIT LE NUMERO DE VOLUME LIBRE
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


    declare											--| LOT 6H : LE DOSSIER PARENT EXISTE-T-IL ENCORE ? (UNE
      LIEN	: KTLEAF;										--| REFERENCE GARDEE APRES SA DESTRUCTION FAISAIT UN ELEMENT
      CLETROUVEE	: KTKEY;										--| ORPHELIN, PUIS LEAFNOTFOUND)
    begin
      CATTREES.BTFIND( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> FOLD.ID), CLETROUVEE, LIEN );
    exception
      when CATTREES.LEAFNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
    end;
    CATTREES.BTRESERVE( DVI.CATTREE, 2 );								--| LOT 6H : DEUX INSERTIONS VONT SUIVRE ; SI LE VOLUME EST PLEIN,
												--| USE_ERROR ICI, AVANT D'AVOIR RIEN CHANGE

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
is												--| LA CLE DE L'ENREGISTREMENT BUREAU CHANGE : SUPPRESSION PUIS
  DVI		: DSK_VOL_INFO		renames VCB( FOLD.VOL ).DSK_INFO;				--| INSERTION
  ANCIENNE	: constant KTKEY	:= (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM);
  NOUVELLE	: constant KTKEY	:= (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NOUVEAU);
  BUREAU	: KTLEAF;
  CLETROUVEE	: KTKEY;
  PRIS		: FILNAM		:= NOUVEAU;
  TROUVE		: BOOLEAN;
begin
  if NOUVELLE = ANCIENNE then										--| NOM INCHANGE
    return;
  end if;
  begin
    CATTREES.BTFIND( DVI.CATTREE, ANCIENNE, CLETROUVEE, BUREAU );						--| L'ELEMENT A RENOMMER
  exception
    when CATTREES.LEAFNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
  end;
  if BUREAU.DINFO.ELTYP = FILE_ELT and then ( NAM.S( 1 ) = '#' ) /= ( NOUVEAU.S( 1 ) = '#' ) then			--| LOT 6H : LE "#" DE TETE DIT QUELLE PARTIE (DONNEES OU
    raise IO_EXCEPTIONS.NAME_ERROR;									--| RESSOURCES) PORTE LE CONTENU : LE POSER OU L'OTER FAISAIT
  end if;												--| PARAITRE LE FICHIER VIDE
  CHERCHE_NOM( FOLD, PRIS, TROUVE );									--| LE NOUVEAU NOM EST-IL DEJA PRIS ? (LOT 6H : A LA CASSE PRES ;
  if TROUVE and then not MEME_NOM( PRIS, NAM ) then							--| S'IL N'EST PRIS QUE PAR L'ELEMENT LUI-MEME, C'EST SA CASSE
    raise IO_EXCEPTIONS.USE_ERROR;									--| QUE L'ON CHANGE)
  end if;
  CATTREES.BTRESERVE( DVI.CATTREE, 1 );									--| LOT 6H : L'INSERTION AURA SES NOEUDS
  CATTREES.BTDELETE( DVI.CATTREE, ANCIENNE );
  CATTREES.BTADD   ( DVI.CATTREE, NOUVELLE, BUREAU );							--| MEME ENREGISTREMENT BUREAU SOUS LA NOUVELLE CLE
  if BUREAU.DINFO.ELTYP = FOLDER_ELT then								--| LE LIEN REMONTANT D'UN DOSSIER PORTE SON NOM
    CATTREES.BTMODIFY( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> BUREAU.DINFO.IFOL),
			 (LTYPE=> UP_LNK, IUP_OWNER=> FOLD.ID, NAM=> NOUVEAU) );
    if BUREAU.DINFO.IFOL = 1 then									--| RACINE : C'EST AUSSI LE NOM DU VOLUME
      DVI.NOM := NOUVEAU;
    end if;
  else												--| LOT 6H : UN FICHIER OUVERT SUIT SON NOM (LE BLOC DE CONTROLE
    declare											--| GARDAIT L'ANCIEN : DELETE NE TROUVAIT PLUS LE FICHIER)
      VT		: VOLS.TABLE_ELEMENTS	renames VCB( FOLD.VOL ).HVOL.all.all.T;
      F		: OFILE_NUMBER		:= VCB( FOLD.VOL ).HVOL.all.all.E.OPENFILES;
    begin
      while F /= 0 loop
        if VT( F ).IFIL = BUREAU.DINFO.IFIL then
          VT( F ).NAM := NOUVEAU;
        end if;
        F := VT( F ).NEXT;
      end loop;
    end;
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
  declare												--| LE NOM EST-IL DEJA PRIS DANS LA DESTINATION ? (LOT 6H : A LA
    PRIS	: FILNAM	:= NAM;										--| CASSE PRES)
    TROUVE	: BOOLEAN;
    LIEN	: KTLEAF;
  begin
    CHERCHE_NOM( VERS, PRIS, TROUVE );
    if TROUVE then
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    begin												--| LOT 6H : LA DESTINATION EXISTE-T-ELLE ENCORE ? (SINON
      CATTREES.BTFIND( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> VERS.ID), CLETROUVEE, LIEN );			--| L'ELEMENT PARTAIT DANS UN DOSSIER DETRUIT)
    exception
      when CATTREES.LEAFNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
    end;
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
      CATTREES.BTRESERVE( DVI.CATTREE, 1 );								--| LOT 6H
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
      CATTREES.BTRESERVE( DVI.CATTREE, 2 );								--| LOT 6H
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
is												--| LOT 6H : L'ORDRE EST REFAIT. LE FICHIER EST CHERCHE D'ABORD,
  VR			: VCB_REC		renames VCB( FOLD.VOL );					--| SANS RIEN PRENDRE (LE BLOC DE CONTROLE PRIS EN PREMIER RESTAIT
  DATAFORK		: constant BOOLEAN	:= not ( NAM.LEN > 0 and then NAM.S( 1 ) = '#' );			--| PERDU POUR LE VOLUME SUR UN REFUS) ; LES DEUX
  CLETROUVEE		: KTKEY;									--| CHAINES SONT ALLOUEES AVANT DE TOUCHER A LA TABLE DES BLOCS
  KTL			: KTLEAF;									--| DE CONTROLE, QU'UNE ALLOCATION PEUT DEPLACER, ET DANS LA
  IFIL			: FIL_ID;									--| ZONE DU SYSTEME (ELLES VIVENT AUTANT QUE LE FICHIER OUVERT)
  LEOF, PEOF		: LONG;
  XT			: XTTRIPLE;
  ALLOC			: ALB_SIZ		:= VR.DSK_INFO.INFO.ALLOCATION;				--| LE CLUMP DU VOLUME
  CHANGE			: BOOLEAN		:= FALSE;
  JUMEAU			: OFILE_NUMBER	:= VR.HVOL.all.all.E.OPENFILES;
  HN, HF			: TOOL_UTILS.STRING_HDL;
  F			: FILE_TYPE;
begin
  begin
    CATTREES.BTFIND(	T	=> VR.DSK_INFO.CATTREE,
			KEY	=> (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM),
			TROUVEE	=> CLETROUVEE,
			DATA	=> KTL
	         );
  exception
    when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND =>							--| ELEMENT ABSENT
      raise IO_EXCEPTIONS.NAME_ERROR;
  end;
  if KTL.DINFO.ELTYP /= FILE_ELT then									--| VERIFIER QUE LE NOM DESIGNE BIEN UN FICHIER SINON ERREUR
    raise IO_EXCEPTIONS.NAME_ERROR;
  end if;
  IFIL := KTL.DINFO.IFIL;

  while JUMEAU /= 0 loop										--| LE FICHIER EST-IL DEJA OUVERT ?
    exit when VR.HVOL.all.all.T( JUMEAU ).IFIL = IFIL;
    JUMEAU := VR.HVOL.all.all.T( JUMEAU ).NEXT;
  end loop;
  if JUMEAU /= 0 then										--| OUI : SON ETAT EST CELUI DU CHEMIN DEJA OUVERT (LE CATALOGUE
    LEOF	 := VR.HVOL.all.all.T( JUMEAU ).LEOF;								--| N'EST PEUT-ETRE PAS A JOUR)
    PEOF	 := VR.HVOL.all.all.T( JUMEAU ).PEOF;
    XT	 := VR.HVOL.all.all.T( JUMEAU ).EXT;
    ALLOC	 := VR.HVOL.all.all.T( JUMEAU ).ALLOC;
    CHANGE := VR.HVOL.all.all.T( JUMEAU ).FLAGS( FILECHANGED );
  else
    begin
      CATTREES.BTFIND(	T	=> VR.DSK_INFO.CATTREE,						--| PUIS CHERCHER LE FILE REC
			KEY	=> (FILE_REC, FOLD.ID, IFIL),
			TROUVEE	=> CLETROUVEE,
			DATA	=> KTL
                     );
    exception
      when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND =>							--| CATALOGUE INCOHERENT
        raise IO_EXCEPTIONS.DEVICE_ERROR;
    end;                  
    if DATAFORK then										--| PARTIE DATA
      LEOF := KTL.DAT_LEOF;										--| PRENDRE LES FINS LOGIQUE, PHYSIQUE ET TRIPLET EXTENSION
      PEOF := KTL.DAT_PEOF;
      XT	 := KTL.DAT_XTT;
    else												--| PARTIE RESOURCE
      LEOF := KTL.RES_LEOF;
      PEOF := KTL.RES_PEOF;
      XT	 := KTL.RES_XTT;
    end if;
  end if;

  declare
    Z			: constant MEMORY.ZONE	:= MEMORY.GET_ZONE;
  begin
    MEMORY.SET_ZONE( MEMORY.SYSTEM_ZONE );
    begin
      HN := TOOL_UTILS.NEW_STRING( NAME );								--| NOM DE FICHIER COMPLET AVEC CHEMIN
      HF := TOOL_UTILS.NEW_STRING( FORM );								--| OPTIONS EVENTUELLES
      F  := ALLOCENQUEUEFCB( FOLD.VOL );								--| USE_ERROR S'IL Y A TROP DE FICHIERS OUVERTS
    exception
      when others =>
        if not TOOL_UTILS.STRS."="( HN, null ) then TOOL_UTILS.STRS.DISPOS_HANDLE( HN ); end if;
        if not TOOL_UTILS.STRS."="( HF, null ) then TOOL_UTILS.STRS.DISPOS_HANDLE( HF ); end if;
        MEMORY.SET_ZONE( Z );
        raise;
    end;
    MEMORY.SET_ZONE( Z );
  end;

  VR.HVOL.all.all.T( F.IDX ) := (									--| REMPLIR LE FCB
                        NEXT		=> VR.HVOL.all.all.E.OPENFILES,					--| POUR LE CHAINAGE
                        VOL		=> F.VOL,								--| VOLUME SUPPORT
                        DATAFORK	=> DATAFORK,							--| NATURE DATA OU RESOURCE
                        IOWNER	=> FOLD.ID,							--| ID DU PARENT
                        IFIL		=> IFIL,								--| ID DE FICHIER
                        FLAGS		=> ( OPENED => TRUE, FILECHANGED => CHANGE, others => FALSE ),		--| OUVERT (LOT 6H : CONTROLE_FICHIER S'Y FIE)
                        NAM		=> NAM,								--| LE NOM SIMPLE
                        LEOF		=> LEOF,								--| FIN LOGIQUE
                        PEOF		=> PEOF,								--| FIN PHYSIQUE
                        MARK		=> 0,								--| MARQUE AU DEBUT
                        ALLOC		=> ALLOC,								--| NOMBRE DE BLOCS PRIS A CHAQUE ALLOCATION
                        EXT		=> XT,								--| LE TRIPLET INITIAL D'EXTENSIONS
                        SHARED_STATUS	=> NO,
                        MODE		=> MODE,								--| MODE D'OUVERTURE ADA
                        NAME		=> HN,
                        FORM		=> HF,
                        OUVREUR	=> NOYAU.CUR_TSK							--| LOT 6K
                        );
  VR.HVOL.all.all.E.OPENFILES := F.IDX;
  FILE := F;											--| FILE N'EST CHANGE QUE SI L'OUVERTURE A REUSSI

end	SYNC_OPEN;
	---------


				----------
	procedure			SYNC_FLUSH			( FILE :FILE_TYPE )
is												--| LOT 6H : LES PAGES NE SONT PLUS REPEREES PAR LEUR FICHIER ;
begin												--| ECRIRE UN FICHIER, C'EST ECRIRE LE VOLUME, QUI RESTE AINSI
  SYNC_FLUSH( FILE.VOL );										--| COHERENT SUR LE DISQUE (CATALOGUE ET CARTE COMPRIS)

end	SYNC_FLUSH;
	----------


				----------
	procedure			SYNC_CLOSE			( FILE :in out FILE_TYPE )

is												--| LOT 6H : UN FICHIER MODIFIE EST REPORTE AU CATALOGUE ET LE
  HN			: TOOL_UTILS.STRING_HDL	:= VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).NAME;	--| VOLUME ECRIT (SYNC_FLUSH) ; UN FICHIER SEULEMENT LU NE FAIT
  HF			: TOOL_UTILS.STRING_HDL	:= VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).FORM;	--| RIEN ECRIRE. LE BLOC DE CONTROLE EST RENDU (IL NE L'ETAIT
begin												--| PAS), SES DEUX CHAINES AUSSI (ELLES RESTAIENT ALLOUEES)
  if VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).FLAGS( FILECHANGED ) then
    SYNC_FLUSH( FILE.VOL );
  end if;
  LIBERE_FCB( FILE );
  if not TOOL_UTILS.STRS."="( HN, null ) then TOOL_UTILS.STRS.DISPOS_HANDLE( HN ); end if;
  if not TOOL_UTILS.STRS."="( HF, null ) then TOOL_UTILS.STRS.DISPOS_HANDLE( HF ); end if;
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
  VT			: VOLS.TABLE_ELEMENTS	renames VCB( FILE.VOL ).HVOL.all.all.T;
  FOLD		: constant FOLDER	:= ( FILE.VOL, VT( FILE.IDX ).IOWNER );					--| RELEVES AVANT LA FERMETURE, QUI REND LE FCB
  NAM			: constant FILNAM	:= VT( FILE.IDX ).NAM;					--| LOT 6H : LE NOM DE L'ELEMENT OUVERT, TEL QUEL ("#NOM" PERDAIT
  IFIL			: constant FIL_ID	:= VT( FILE.IDX ).IFIL;					--| SON "#" : C'EST UN AUTRE ELEMENT, "NOM", QUI ETAIT DETRUIT)
  F			: OFILE_NUMBER	:= VCB( FILE.VOL ).HVOL.all.all.E.OPENFILES;
begin
  while F /= 0 loop											--| LOT 6H : UN AUTRE CHEMIN D'ACCES L'OUVRE : REFUS (fBsyErr)
    if F /= FILE.IDX and then VT( F ).IFIL = IFIL then							--| AVANT DE FERMER (LE FICHIER ETAIT FERME, PUIS LE REFUS
      raise IO_EXCEPTIONS.USE_ERROR;									--| VENAIT)
    end if;
    F := VT( F ).NEXT;
  end loop;
  SYNC_CLOSE ( FILE );										--| SANS REPRENDRE LE VERROU DU VOLUME (CLOSE LE REPRENAIT :
  SYNC_DELETE( FOLD, NAM, FILE_ELT );									--| BLOCAGE ; LE FCB ETAIT LU APRES SA LIBERATION)

end	SYNC_DELETE;
	-----------


                                        -------
          procedure			ALLONGE				( FILE :FILE_TYPE;
                                                                                  LEOF :LONG )
is												--| LOT 6H : PORTER LA FIN LOGIQUE A LEOF, EN ALLOUANT CE QUI
  FC			: FCB		renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );		--| MANQUE A LA FIN PHYSIQUE ; USE_ERROR, RIEN DE CHANGE, SI LE
begin												--| VOLUME EST PLEIN
  if LEOF > FC.PEOF then
    declare
      PLUS		: POSITIVE	:= POSITIVE( LEOF - FC.PEOF );
    begin
      SYNC_ALLOCATE( FILE, PLUS, CONTIGUS=> TRUE );
    end;
  end if;
  FC.LEOF := LEOF;
  FC.FLAGS( FILECHANGED ) := TRUE;
  PARTAGE( FILE );

end	ALLONGE;
          -------

                                        ----------
          procedure			RACCOURCIT			( FILE :FILE_TYPE;
                                                                                  LEOF :LONG )
is												--| LOT 6H : RENDRE AU VOLUME LES BLOCS AU-DELA DE LEOF, ARRONDI
  FC			: FCB		renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );		--| AU GROUPE D'ALLOCATION (COMME SetEOF ; SET_SIZE NE RENDAIT
  DVI			: DSK_VOL_INFO	renames VCB( FILE.VOL ).DSK_INFO;				--| RIEN). LES TRIPLETS DE L'ARBRE DES EXTENSIONS SONT PRIS DU
  OCTETS_ALB		: constant LONG	:= LONG( DVI.INFO.LOB_IN_ALB ) * LONG( TYPES.DISK_BLOC'LENGTH );	--| DERNIER AU PREMIER, PUIS LE TRIPLET DU FCB
  GARDE			: LONG		:= ( LEOF + OCTETS_ALB - 1 ) / OCTETS_ALB;			--| BLOCS D'ALLOCATION GARDES

  procedure COUPE ( XTT :in out XTTRIPLE; DEBUT :LONG ) is							--| LE TRIPLET XTT COMMENCE APRES DEBUT BLOCS DU FICHIER :
    CUMUL			: LONG		:= DEBUT;							--| RENDRE CE QUI DEPASSE GARDE
    TAILLE		: LONG;
  begin
    for I in IXT loop
      TAILLE := LONG( XTT( I ).SIZE );
      if TAILLE > 0 then
        if CUMUL >= GARDE then									--| EXTENSION ENTIERE
          LIBERE_EXTENSION( FILE.VOL, XTT( I ) );
          XTT( I ) := ( 1, 0 );
        elsif CUMUL + TAILLE > GARDE then								--| SA FIN
          LIBERE_EXTENSION( FILE.VOL, ( XTT( I ).STARTALB + ALB_SIZ( GARDE - CUMUL ), FALB_SIZ( CUMUL + TAILLE - GARDE ) ) );
          XTT( I ).SIZE := FALB_SIZ( GARDE - CUMUL );
        end if;
        CUMUL := CUMUL + TAILLE;
      end if;
    end loop;
  end COUPE;

begin
  if FC.ALLOC > 1 then
    GARDE := ( GARDE + LONG( FC.ALLOC ) - 1 ) / LONG( FC.ALLOC ) * LONG( FC.ALLOC );
  end if;
  if GARDE * OCTETS_ALB >= FC.PEOF then									--| RIEN A RENDRE
    return;
  end if;
  loop												--| LE DERNIER TRIPLET DU FICHIER DANS L'ARBRE, S'IL EN A
    declare
      TROUVEE		: XTKEY;
      XTT			: XTTRIPLE;
      DEBUT		: LONG;
    begin
      XTTREES.BTFIND( DVI.XTTREE, ( FC.DATAFORK, FC.IFIL, FALB'LAST ), TROUVEE, XTT );
      exit when TROUVEE.DATAFORK /= FC.DATAFORK or TROUVEE.IFIL /= FC.IFIL;
      DEBUT := LONG( TROUVEE.XT0_STARTALBF ) - 1;
      COUPE( XTT, DEBUT );
      if DEBUT >= GARDE then										--| TOUT ENTIER AU-DELA : LE TRIPLET QUITTE L'ARBRE
        XTTREES.BTDELETE( DVI.XTTREE, TROUVEE );
      else											--| IL PORTE LA NOUVELLE FIN : LES PRECEDENTS SONT GARDES
        XTTREES.BTMODIFY( DVI.XTTREE, TROUVEE, XTT );
        exit;
      end if;
    exception
      when XTTREES.LEAFNOTFOUND => exit;
    end;
  end loop;
  COUPE( FC.EXT, 0 );
  FC.PEOF := GARDE * OCTETS_ALB;
  FC.FLAGS( FILECHANGED ) := TRUE;

end	RACCOURCIT;
          ----------
				--------------
	procedure			SYNC_SET_INDEX			( FILE :FILE_TYPE;
                                                                                  TO :NATURAL )
is												--| LOT 6H : LA MARQUE EST POSEE, SANS PLUS. AU-DELA DE LA FIN,
begin												--| SET_INDEX ALLOUAIT ( TO - FIN ) OCTETS A CHAQUE APPEL, SANS
  VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).MARK := LONG( TO );						--| REGARDER LA FIN PHYSIQUE : L'ECRITURE QUI SUIT ALLOUE CE
												--| QU'IL FAUT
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
  if NEW_MARK > NATURAL( FC.LEOF ) then									--| LOT 6H : ALLONGER D'ABORD ; SI LE VOLUME EST PLEIN, USE_ERROR
    ALLONGE( FILE, LONG( NEW_MARK ) );									--| SANS AVOIR RIEN ECRIT (SET_SIZE RAMENERAIT ICI LES MARQUES
  end if;												--| DES AUTRES CHEMINS D'ACCES)
  FC.FLAGS( FILECHANGED ) := TRUE;
                  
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
is												--| LOT 6H : ALLONGER ALLOUE CE QUI MANQUE ; RACCOURCIR REND LES
  VT			: VOLS.TABLE_ELEMENTS	renames VCB( FILE.VOL ).HVOL.all.all.T;			--| BLOCS AU VOLUME ; LES MARQUES DE TOUS LES CHEMINS D'ACCES DU
  F			: OFILE_NUMBER	:= VCB( FILE.VOL ).HVOL.all.all.E.OPENFILES;			--| FICHIER QUI DEPASSENT LA NOUVELLE FIN Y SONT RAMENEES
begin
  if LONG( LEOF ) < VT( FILE.IDX ).LEOF then
    RACCOURCIT( FILE, LONG( LEOF ) );
  end if;
  ALLONGE( FILE, LONG( LEOF ) );									--| POSE LA FIN LOGIQUE ET LA FAIT CONNAITRE AUX AUTRES CHEMINS
  while F /= 0 loop
    if VT( F ).IFIL = VT( FILE.IDX ).IFIL and then VT( F ).MARK > LONG( LEOF ) then
      VT( F ).MARK := LONG( LEOF );
    end if;
    F := VT( F ).NEXT;
  end loop;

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
is												--| LOT 6H : SEULS LES INDICATEURS SONT ECRITS. LES LONGUEURS,
  DVI		: DSK_VOL_INFO	renames VCB( FOLD.VOL ).DSK_INFO;					--| LA VALENCE ET LES IDENTIFICATEURS SONT TENUS PAR FILES (LES
  CLE		: constant KTKEY	:= ( DESK_REC, FOLD.ID, NAM );					--| ECRIRE DEFAISAIT LE CATALOGUE). POUR UN DOSSIER, LA CLE
  CL_1		: KTLEAF;										--| ETAIT CELLE D'UN ENREGISTREMENT FICHIER, AVEC L'IDENTIFICATEUR
  CLETROUVEE	: KTKEY;										--| DE FICHIER D'UN DOSSIER : CONSTRAINT_ERROR
begin
  CATTREES.BTFIND( DVI.CATTREE, CLE, CLETROUVEE, CL_1 );
  if CI.ELTTYPE = FILE_ELT then
    if CL_1.DINFO.ELTYP /= FILE_ELT then
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    CL_1.DINFO.FLAGS := CI.FIL_ATTRIBS;
  else
    if CL_1.DINFO.ELTYP /= FOLDER_ELT then
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    CL_1.DINFO.FLAGS   := CI.FOL_ATTRIBS;
  end if;
  CATTREES.BTMODIFY( DVI.CATTREE, CLE, CL_1 );
exception
  when CATTREES.LEAFNOTFOUND =>									--| ELEMENT ABSENT : NAME_ERROR, COMME GET_CAT_INFO
    raise IO_EXCEPTIONS.NAME_ERROR;

end	SYNC_SET_CAT_INFO;
	-----------------


--======================================================================================================================
end	SYNC;
