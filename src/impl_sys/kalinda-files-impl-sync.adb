with TEXT_IO; use TEXT_IO;
with CALENDAR, UNCHECKED_CONVERSION;

separate( KALINDA.FILES.IMPL )
--======================================================================================================================

		package body			SYNC				is

--======================================================================================================================


				-------------
	procedure			SYNC_ALLOCATE			( FILE :FILE_TYPE;
								  SIZE :in out POSITIVE;
								  CONTIGUS :BOOLEAN := TRUE )
is
begin
  if FILE.VOL = 0 then
null; --    RAISE IO_EXCEPTIONS.STATUS_ERROR;
  end if;

  declare
    VO			: VOLS.OBJET		renames VCB( FILE.VOL ).HVOL.all.all;			--| LE BLOC DE CONTROLE DU VOLUME
    VH			: VOL_HDR			renames VO.E;
    VT			: VOLS.TABLE_ELEMENTS 	renames VO.T;
    FC			: FCB			renames VT( FILE.IDX );
    LOG_BLK_PER_ALL_BLK	: constant LOB_SIZ		:= VCB( FC.VOL ).DSK_INFO.INFO.LOB_IN_ALB;
    ABLOCK_BYTE_SIZE	: constant LONG		:= LONG( LOG_BLK_PER_ALL_BLK ) * LONG( TYPES.DISK_BLOC'LAST );
    NALB_REQUIS		: ALB_SIZ			:= (ALB_SIZ( SIZE ) + FC.ALLOC - 1) / FC.ALLOC;

    ENDALB		: ALB			:= 1;
    NB_FALB_INFILE		: FALB_SIZ		:= FALB_SIZ( FC.PEOF / ABLOCK_BYTE_SIZE );		--| NOMBRE DE BLOCS D'ALLOCATION DU FICHIER


    procedure PROLONGE ( XTR :in out XTREC; NALB_REQUIS :in out ALB_SIZ; POST_END_ALB :in out ALB ) is
      NALB_TROUVE		: ALB_SIZ			:= 0;
      V			: VOLUME			renames FC.VOL;
      NLIM		: ALB			:= VCB( V ).DSK_INFO.INFO.NBOFALB;			--| No DU DERNIER BLOC D'ALLOCATION SUR LE SUPPORT
--      ABM			: ABLOKMAP		:= VH.AMAP;
      subtype BMAP		is BLOKMAP( 1 .. VCB( V ).DSK_INFO.INFO.NBOFALB );
      ABM			: BMAP; for ABM use at VH.AMAP;
    begin
      if XTR.STARTALB = 1 then									--| IL FAUT RESERVER UNE NOUVELLE EXTENSION
        declare
          IALB		: ALB			:= ABM'FIRST;					--| SE METTRE AU PREMIER BLOC D'ALLOCATION
        begin
          while ABM( IALB ) loop									--| TANT QUE BLOC OCCUPE
            IALB:= IALB + 1;										--| ALLER AU SUIVANT
            if IALB >= ABM'LAST then									--| EN CAS DE DEPASSEMENT
null;--              RAISE DISKFULL;									--| C'EST QU'IL N'Y A PLUS UN SEUL BLOC LIBRE !
            end if;
          end loop;
          XTR.STARTALB := IALB;									--| ON EN A UN LIBRE PRIS COMME DEBUT D'EXTENSION

put_line( "SYNC_ALLOCATE ialb = " & ALB'IMAGE( IALB ) );

          NALB_TROUVE  := 1;										--| UN DE TROUVE
          NALB_REQUIS  := NALB_REQUIS - 1;								--| UN DE MOINS A TROUVER
          POST_END_ALB := IALB + 1;									--| POST END : LE SUIVANT
        end;
      else											--| ON ESSAYE DE PROLONGER L'EXTENSION FOURNIE
        POST_END_ALB := XTR.STARTALB + ALB_SIZ( XTR.SIZE );							--| No DE BLOC ALLOCATION JUSTE APRES LA FIN DE L'EXTENSION A PROLONGER
      end if;
 
      if POST_END_ALB <= ABM'LAST									--| SI LE POST END EXISTE
--      and then not VH.AMAP.all( POST_END_ALB ) then							--| ET QU'IL EST LIBRE
      and then not ABM( POST_END_ALB ) then							--| ET QU'IL EST LIBRE

        loop											--| ALLOUER CE QUI EST DISPONIBLE EN PROLONGEMENT DE L'EXTENSION
          ABM( POST_END_ALB ) := TRUE;									--| RESERVER LE BLOC POST FIN
          POST_END_ALB        := POST_END_ALB + 1;							--| MONTER LE POST FIN
          NALB_TROUVE         := NALB_TROUVE + 1;								--| AUGMENTER LE NB DE TROUVES
          NALB_REQUIS         := NALB_REQUIS - 1;								--| DIMINUER LE NOMBRE DE REQUIS
          if NALB_REQUIS <= 0 then									--| ON A TROUVE ASSEZ DE PLACE POUR CE QUI EST DEMANDE, MAIS ON ALLOUE PLUS POUR UN "CLUMP"
            declare
              NBACLP  : ALB_SIZ := VCB( V ).DSK_INFO.INFO.ALLOCATION;						--| NOMBRE DE BLOCS D'ALLOCATION DANS UN GROUPE D'ALLOCATION
              NBASUPL : ALB_SIZ := NBACLP - (NALB_REQUIS mod NBACLP);						--| NOMBRE DE BLOCS A AJOUTER POUR FAIRE UN "CLUMP"
            begin
--              WHILE NOT VH.AMAP.ALL( POST_END_ALB ) AND NBASUPL > 0 LOOP					--| TANT QUE L'ON NE BUTE PAS ET QUE L'ON A PAS UN "CLUMP"
--                IF ENDALB > NLIM THEN									--| SI L'ON ARRIVE EN LIMITE
--                  EXIT;										--| ARRETER L'ALLOCATION
--                END IF;
--                ABM( POST_END_ALB ) := TRUE;								--| CONTINUER A ALLOUER LE SUPPLEMENT DE "CLUMP"
--                POST_END_ALB        := POST_END_ALB + 1;							--| MONTER
--                NALB_TROUVE         := NALB_TROUVE + 1;							--| AUGMENTER LE TROUVE
--                NBASUPL             := NBASUPL - 1;							--| DECOMPTER LE SUPPLEMENT DE "CLUMP"
--              END LOOP;
              exit;
            end;
          end if;
          exit when ABM( POST_END_ALB );								--| ARRETER L'ALLOCATION SUR UN BLOC BUTEE DEJA ALLOUE
        end loop;
      end if;

      if NALB_TROUVE /= 0 then
        XTR.SIZE       := XTR.SIZE + FALB( NALB_TROUVE );							--| AUGMENTER LA TAILLE DE L'EXTENSION PROLONGEE
        FC.PEOF        := FC.PEOF + LONG( NALB_TROUVE ) * ABLOCK_BYTE_SIZE;					--| METTRE A JOUR LA FIN PHYSIQUE
        NB_FALB_INFILE := FALB( FC.PEOF / ABLOCK_BYTE_SIZE );						--| METTRE A JOUR LE BLOC DE FIN PHYSIQUE
      end if;

    end PROLONGE;

  begin
PROLONGE_EXTENSION:
    declare
      CUMUL		: FALB_SIZ	:= 0;							--| POUR CUMULER LE NB DE BLOCS TROUVES AUF IL DU PARCOURS DES EXTENSIONS
      TROUVE		: BOOLEAN;								--| SI L'ON A TROUVE L'EXTENSION DANS LE TRIPLET CONSIDERE
      IX			: IXT;									--| L'INDICE DE L'EXTENSION DANS LE TRIPLET

      procedure FIND_IX ( XT :XTTRIPLE; CUMUL :in out FALB_SIZ; TROUVE :out BOOLEAN; IX :out IXT ) is
        I		: IXT	:= IXT'FIRST;								--| PREMIERE EXTENSION DU TRIPLET
      begin
        if XT(IXT'FIRST).SIZE /= 0 then									--| SI L'EXTENSION EXISTE (A LA PREMIERE ALLOCATION SUR FICHIER VIDE ELLE N'EXISTE PAS)
          loop
            CUMUL := CUMUL + XT( I ).SIZE;								--| CUMULER LA TAILLE DE L'EXTENSION PRESENTE
            if CUMUL >= NB_FALB_INFILE then								--| COMMENCER PAR CE TEST, STOP POURRAIT ETRE NUL
              TROUVE := TRUE;
              IX     := I; return;
            end if;
            exit when I = IXT'LAST;									--| SORTIR DE LA BOUCLE AU DERNIER INDICE
            I := I + 1;										--| PASSER A L'EXTENSION SUIVANTE
          end loop;
        end if;
        TROUVE := FALSE; IX := I;								--| LE TRIPLET NE CONTIENT PAS L'EXTENSION DE FIN (IX=IXT'LAST) OU ELLE N'EXISTE PAS (IX=IXT'FIRST)
      end FIND_IX;

    begin
      FIND_IX( FC.EXT, CUMUL, TROUVE, IX );								--| CHERCHER L'INDICE DE L'EXTENSION DE FIN DE FICHIER DANS LE PREMIER TRIPLET
      if TROUVE											--| L'EXTENSION A ETE TROUVEE
      or else IX = IXT'FIRST then									--| L'EXTENSION N'A PAS ETE TROUVEE MAIS LE FICHIER EST VIDE
        PROLONGE( FC.EXT( IX ), NALB_REQUIS, ENDALB );							--| ALLONGER L'EXTENSION APRES EVENTUELLE RECHERCHE DE DEBUT
      else											--| ON A PARCOURU LE TRIPLET, L'EXTENSION N'EST DONC PAS DANS LE TRIPLET CONSIDERE
        declare
          KEY		: XTKEY		:= (FC.DATAFORK, FC.IFIL, NB_FALB_INFILE);
          TROUVEE		: XTKEY;
          XTT		: XTTRIPLE;
        begin
          XTTREES.BTFIND( VCB( FC.VOL ).DSK_INFO.XTTREE, KEY, TROUVEE, XTT );					--| CHERCHER LE TRIPLET DANS L'ARBRE DES EXTENSIONS
          if TROUVEE.DATAFORK /= FC.DATAFORK or TROUVEE.IFIL /= FC.IFIL then					--| S'IL N'Y EST PAS
null;--            RAISE INTERNALEXCEPTION;								--| C'EST ANORMAL
          end if;
          FIND_IX( XTT, CUMUL, TROUVE, IX );								--| CHERCHER L'INDICE DE TRIPLET DE L'EXTENSION
          if not TROUVE then										--| SI ON N'EN TROUVE PAS
null;--            RAISE INTERNALEXCEPTION;								--| C'EST ANORMAL
          end if;
          PROLONGE( XTT( IX ), NALB_REQUIS, ENDALB );							--| PROLONGER L'EXTENSION DE FIN
          XTTREES.BTMODIFY( VCB( FC.VOL ).DSK_INFO.XTTREE, KEY, XTT );					--| MODIFIER
        end;
      end if;
    end PROLONGE_EXTENSION;

AJOUTE_EXTENSIONS:
    while NALB_REQUIS > 0 loop									--| LE PROLONGEMENT N'A PAS SUFFI A SATISFAIRE LA REQUETE
      declare
        KEY		: XTKEY		:= (FC.DATAFORK, FC.IFIL, NB_FALB_INFILE + 1);			--| UNE NOUVELLE CLE
        XTT		: XTTRIPLE	:= (others => (1, 0));					--| NOUVEAU TRIPLET
        IX		: IXT		:= IXT'FIRST;
      begin
        loop											--| LE PROLONGEMENT N'A PAS SUFFI A SATISFAIRE LA REQUETE
          PROLONGE( XTT( IX ), NALB_REQUIS, ENDALB );							--| ETENDRE L'EXTENSION D'INDICE IX
          exit when NALB_REQUIS <= 0 or else IX = IXT'LAST;
          IX:= IX + 1;
        end loop;
        XTTREES.BTADD( VCB( FILE.VOL ).DSK_INFO.XTTREE, KEY, XTT );						--| AJOUTER LE TRIPLE A L'ARBRE
      end;
    end loop AJOUTE_EXTENSIONS;
  end;
end	SYNC_ALLOCATE;
	--------------------------------------------------------------------------------------------------------------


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
  if not VCB(VOL).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then
    declare
      PREC	: VOLUME;
    begin
      FINDVOL ( VOL, PREC );
      if PREC /= NO_VOLUME then
        VCB( PREC ).NEXT := VCB( VOL ).NEXT;
      else
        LISTE_DES_VOLUMES := VCB( VOL ).NEXT;
      end if;
    end;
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
  OFFLINEBODY( VOL );

end	SYNC_OFFLINE;
	------------


				----------
	procedure			SYNC_EJECT			( VOL :VOLUME )
is
begin
  SYNC_OFFLINE( VOL );
--|	COMMANDES D EJECTION A METTRE DEPEND DU MATERIEL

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
      when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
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


				-----------
	procedure			SYNC_DELETE			( FOLD     :FOLDER;
								  NAM      :FILNAM;
								  ELT_TYPE :CAT_ELTTYPE )
is
begin
  declare
    DVI		: DSK_VOL_INFO		renames  VCB(FOLD.VOL).DSK_INFO;
    VI		: VOL_INFO		renames DVI.INFO;
    CLE		: constant KTKEY		:= ( KEY_TYPE => DESK_REC, IOWNER => FOLD.ID, NAM => NAM );
    DESKLEAF		: KTLEAF;
    TROUVEE		: KTKEY;
  begin
    begin
      CATTREES.BTFIND   ( DVI.CATTREE, CLE, TROUVEE, DESKLEAF );
    exception
      when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
    end;
    CATTREES.BTDELETE ( DVI.CATTREE, CLE );								--| LE KTLEAF A FINFO
    CATTREES.BTDELETE ( DVI.CATTREE,
	    ( KEY_TYPE=> UP_LNK, IOWNER=> FOLD.ID ) );							--| LE KTLEAF A UP_LNK
         
    VI.MODIF_DATE := CALENDAR.CLOCK;									--| MAJ DE LA DATE DE MODIFICATION DU VOLUME
  end;
  SYNC_FLUSH( FOLD.VOL );										--| MAJ DU VOLUME

end	SYNC_DELETE;
	-----------


				-----------
	procedure			SYNC_DELETE			( FILE :in out FILE_TYPE )
is
  DESKLEAF		: KTLEAF;
  TROUVEE			: KTKEY;
  DVI			: DSK_VOL_INFO		renames VCB( FILE.VOL ).DSK_INFO;
  VI			: VOL_INFO		renames DVI.INFO;
  FC			: FCB			renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );
  CLE			: constant KTKEY		:= ( KEY_TYPE =>DESK_REC, IOWNER =>FC.IOWNER, NAM =>FC.NAM );
begin
  CLOSE          ( FILE );

  begin
    CATTREES.BTFIND( DVI.CATTREE, CLE, TROUVEE, DESKLEAF );
  exception
    when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
  end;
            
  declare
    DATAXTTS		: BOOLEAN		:= FALSE;
    CLECHERCHEE		: constant XTKEY	:= (DATAFORK =>TRUE, IFIL =>DESKLEAF.DINFO.IFIL, XT0_STARTALBF =>FALB'LAST);
  begin
    loop
      loop
        declare
          CLETROUVEE	: XTKEY;
          XTT        	: XTTRIPLE;
        begin
          XTTREES.BTFIND ( DVI.XTTREE, CLECHERCHEE, CLETROUVEE, XTT );
          exit when CLETROUVEE.IFIL /= CLECHERCHEE.IFIL;
        end;
      end loop;
      exit when DATAXTTS;
      DATAXTTS := TRUE;
    end loop;
  end;
  CATTREES.BTDELETE( DVI.CATTREE, CLE );								--| LE KTLEAF A FINFO
  CATTREES.BTDELETE( DVI.CATTREE, ( KEY_TYPE	=> FILE_REC,
			      IOWNER	=> FC.IOWNER,
			      IFIL	=> DESKLEAF.DINFO.IFIL )
			    );
  VI.NBOFFILES:= VI.NBOFFILES - 1;									--| DECREMENTER LE NOMBRE DE FICHIERS
      
  VI.MODIF_DATE := CALENDAR.CLOCK;									--| MAJ DE LA DATE DE MODIFICATION DU VOLUME
  SYNC_FLUSH( FILE.VOL );										--| MAJ DU VOLUME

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
  FC.MARK    := FC.MARK + LONG( NB_BYTES );								--| MONTER LA MARQUE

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
