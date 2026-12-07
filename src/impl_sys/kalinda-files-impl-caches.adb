--	1	2	3	4	5	6	7	8	9	10	11	12

with UNCHECKED_CONVERSION;

separate( KALINDA.FILES.IMPL )


			package body	CACHES			is




	function			NEWCACHE			( VOL :VOLUME )
							return BLOC_CACHE


  is
    C		: CD_PTRS.PTR		:= CD_PTRS.NEW_PTR;						--| ALLOUER LA MEMOIRE POUR LE CACHE
    CD		: CACHE_DESC		renames C.all.O;						--| RENOMMAGE COMMODE PPOUR L OBJET CACHE
  begin
    CD.VOL    := VOL;										--| VOLUME PROPRIETAIRE DU CACHE
    CD.RECENT := CACHE_PAGE'FIRST;									--| INIT RECENT A PREMIERE PAGE
    CD.OLD    := CACHE_PAGE'LAST;									--| INIT ANCIENNE A DERNIERE
				INIT_PAGES:
    for B in CD.PAG'range loop
      CD.PAG( B ).INVALID := TRUE;									--| TOUTES PAGES INVALIDES
      CD.PAG( B ).MODIFIED := FALSE;									--| ET NON MODIFIEES (INDETERMINE : FLUSH POUVAIT ECRIRE UNE PAGE VIDE)
      CD.PAG( B ).IPREC   := PAGE_INDEX( B ) - 1;								--| DOUBLE CHAINAGE
      CD.PAG( B ).INEXT   := PAGE_INDEX( B ) + 1;
    end loop INIT_PAGES;

    return BLOC_CACHE( C );										--| RETOUR DU CACHE

  end	NEWCACHE;



	function			  "/"			( NB :FLOB;				--| POUR OBTENIR LA TAILLE D'UN ENSEMBLE DE BLOCS LOGIQUES FICHIER EN NB DE BLOCS ALLOCATION FICHIER
							  T :LOB_SIZ )
							return FALB
  is
  begin return FALB( NB ) / FALB( T );

  end	"/";




	function			"MOD"			( NB :FLOB;
							  T  :LOB_SIZ )
							return FLOB_SIZ
  is
  begin return FLOB_SIZ( NB mod FLOB( T ) );

  end	"MOD";




	function			  "*"			( NA :ALB_OFS;
							  T  :LOB_SIZ )
							return LOB_SIZ
  is
  begin return LOB_SIZ(NA) * T;

  end	"*";


										pragma PAGE;

	procedure			FABLK_TO_PABLK_BYTRIPLE		( XTT	         :XTTRIPLE;		--| TRADUCTION D UN NUM DE BLOC ALLOCATION FICHIER EN NUM BLOC ALLOCATION PERIPHERIQUE
								  TAILLECUMULEE    :in out FALB_SIZ;
								  NFABLK	         :FALB;
								  NDABLK	         :out ALB;
								  CONTINUER, SITUE :out BOOLEAN )
  is
    TAILLEANTECUMUL		: FALB_SIZ;
  begin
				LOOP_EXTENTS_OF_TRIPLET:
    for IX in IXT'FIRST..IXT'LAST loop									--| POUR TOUTES LES EXTENSIONS DU TRIPLET
      if XTT( IX ).SIZE = 0 then									--| SI L'EXTENSION EST DE TAILLE NULLE (EN FAIT PAS D'EXTENSION)
        CONTINUER := FALSE;										--| ARRETE
        SITUE     := FALSE;										--| INDIQUER QUE LE ABLOC CHERCHE N'A PAS ETE TROUVE
        NDABLK    := 1;										--| LOT 6H : SANS VALEUR ( XTT( IX-1 ) LEVAIT CONSTRAINT_ERROR
												--| POUR UN FICHIER SANS BLOC)
        return;
      end if;

      TAILLEANTECUMUL := TAILLECUMULEE;
      TAILLECUMULEE   := TAILLECUMULEE + XTT( IX ).SIZE;							--| SAUVER LA TAILLE CUMULEE ET L'AUGMENTER
      if NFABLK <= TAILLECUMULEE then									--| SI LE No DE FABLOC EST SOUS LE CUMUL
        CONTINUER := FALSE;										--| ARRETER
        SITUE     := TRUE;										--| ON A TROUVE
        NDABLK    := XTT( IX ).STARTALB + ALB_SIZ( NFABLK-1 - TAILLEANTECUMUL );				--| RENDRE LE No DU ABLOC DISQUE
        return;
      end if;

    end loop LOOP_EXTENTS_OF_TRIPLET;
												--| LE FABLOC EST AU DELA DES EXTENSIONS DU TRIPLET
    NDABLK    := XTT( IXT'LAST ).STARTALB + ALB_SIZ( XTT( IXT'LAST ).SIZE );					--| RENDRE LE DERNIER ABLOC DISQUE
    CONTINUER := TRUE;										--| POUR L'EXTERIEUR : IL FAUT POURSUIVRE
    SITUE     := FALSE;										--| LE BLOC N'A PAS ETE SITUE

  end	FABLK_TO_PABLK_BYTRIPLE;



	procedure			FABLK_TO_PABLK			( FIL    :FILE_TYPE;
								  NFABLK :FALB;
								  NDABLK :out ALB )
  is
    SITUE,
    CONTINUER		: BOOLEAN;
    TAILLECUMULEE		: FALB_SIZ	:= 0;
    FC			: FCB		renames VCB(FIL.VOL).HVOL.all.all.T(FIL.IDX);
  begin
    FABLK_TO_PABLK_BYTRIPLE ( FC.EXT, TAILLECUMULEE, NFABLK, NDABLK, CONTINUER, SITUE );				--| COMMENCER LA RECHERCHE AVEC LE PREMIER TRIPLET DU FICHIER

    if SITUE then											--| TROUVE DANS LE TRIPLET DU FCB
      return;
    end if;
    if not CONTINUER then										--| LOT 6H : AU-DELA DE LA FIN PHYSIQUE : LE BLOC N'EXISTE PAS
      raise IO_EXCEPTIONS.DEVICE_ERROR;									--| (UN NUMERO SANS VALEUR ETAIT RENDU, ET LE BLOC LU OU ECRIT)
    end if;

    declare
      KEY			: XTKEY		 := (FC.DATAFORK, FC.IFIL, NFABLK);
      TROUVEE		: XTKEY;
      XTT			: XTTRIPLE;
    begin
      FINDXTT ( FIL, KEY, TROUVEE, XTT );								--| CHERCHER DANS L'ABRE DES EXTENSIONS LE TRIPLET CONCERNANT LE FABLOC
      if TROUVEE.DATAFORK /= FC.DATAFORK or TROUVEE.IFIL /= FC.IFIL then					--| PAS DE CORRESPONDANCE DE TYPE OU DESACCORD DE No FICHIER
        raise INTERNALEXCEPTION;									--| PROBLEME, NE DEVRAIT PAS SE PRODUIRE
      end if;
      TAILLECUMULEE := FALB_SIZ( TROUVEE.XT0_STARTALBF ) - 1;						--| LE TRIPLET TROUVE COMMENCE AU BLOC XT0_STARTALBF DU FICHIER
												--| (LE CUMUL ETAIT CELUI DU SEUL PREMIER TRIPLET : FAUX DES LE
												--| TROISIEME TRIPLET)
      FABLK_TO_PABLK_BYTRIPLE( XTT, TAILLECUMULEE, NFABLK, NDABLK, CONTINUER, SITUE );				--| TROUVER LE DABLOC
      if not SITUE then										--| LOT 6H
        raise IO_EXCEPTIONS.DEVICE_ERROR;
      end if;
    end;

  end	FABLK_TO_PABLK;



	function			FLOB_TO_LOB			( FIL :FILE_TYPE;			--| TRADUCTION D'UN NUM DE BLOC LOGIQUE FICHIER EN BLOC LOGIQUE DISQUE
								  B   :FLOB )
								return LOB
  is
    DSK_INFO		: DSK_VOL_INFO		renames VCB( FIL.VOL ).DSK_INFO;
    ABLKSIZ		: LOB_SIZ 		:= DSK_INFO.INFO.LOB_IN_ALB;
    NFABLK		: FALB;
    OFS			: FLOB_SIZ;
    NDABLK		: ALB;
  begin												--| ATTENTION PAS DE CONTROLE SI B EST HORS FICHIER
    if ABLKSIZ /= 1 then
      NFABLK := FALB( B / ABLKSIZ ) + 1;   OFS := B mod ABLKSIZ;
    else
      NFABLK := FALB( B );   OFS := 0;
    end if;

    FABLK_TO_PABLK( FIL, NFABLK, NDABLK );
    return ( ALB_OFS( NDABLK )-1 ) * ABLKSIZ + DSK_INFO.FIRSTALLOCLOB + LOB_OFS( OFS );

  end	FLOB_TO_LOB;
										pragma PAGE;



	procedure			WRITEBACK				( C  :BLOC_CACHE;
								  CP :CACHE_PAGE )
  is
    CD		: CACHE_DESC		renames C.all.O;

    procedure DISK_BLOC_OUTPUT is new DEVICES.OUTPUT( TYPES.DISK_BLOC );

  begin
    DISK_BLOC_OUTPUT ( VCB( CD.VOL ).HVOL.all.all.E.PERIPH, POSITIVE( CD.PAG( CP ).BLOC_DISQUE ), CD.PAG( CP ).BLK );	--| LOT 6H : LA PAGE PORTE SON BLOC DU DISQUE

  end	WRITEBACK;




	function			GETNEWPAGE			( C :BLOC_CACHE )
								return CACHE_PAGE
  is
    CD		: CACHE_DESC		renames C.all.O;
    N		: CACHE_PAGE		:= CD.OLD;						--| PRENDRE LA QUEUE
  begin
    if N /= CD.RECENT then										--| LA QUEUE PASSE EN TETE (PREMIER ENTRE, PREMIER SORTI). LE
      CD.OLD                  := CACHE_PAGE( CD.PAG( N ).IPREC );						--| CHAINAGE N'ETAIT TENU QUE D'UN COTE : APRES 126 PAGES
      CD.PAG( CD.OLD ).INEXT	:= 0;									--| NEUVES, LA QUEUE ATTEIGNAIT LA PAGE 1, DE PRECEDENT 0 :
      CD.PAG( N ).IPREC       := 0;									--| CACHE_PAGE( 0 ) LEVAIT CONSTRAINT_ERROR
      CD.PAG( N ).INEXT       := PAGE_INDEX( CD.RECENT );
      CD.PAG( CD.RECENT ).IPREC := PAGE_INDEX( N );
      CD.RECENT               := N;
    end if;

    if not CD.PAG( N ).INVALID and then CD.PAG( N ).MODIFIED then						--| LA PAGE CHASSEE EST ECRITE SI ELLE EST MODIFIEE
      WRITEBACK( C, N );
    end if;
    CD.PAG( N ).INVALID  := TRUE;									--| LOT 6H : RENDUE INVALIDE ; C'EST A L'APPELANT DE LA VALIDER
    CD.PAG( N ).MODIFIED := FALSE;									--| UNE FOIS REMPLIE (VALIDEE ICI AVEC SON ANCIENNE IDENTITE,
												--| ELLE POUVAIT ETRE PRISE POUR LE BLOC DEMANDE)
    return N;

  end	GETNEWPAGE;




	function			CHERCHE				( C   :BLOC_CACHE;
                                                                                  B :LOB )
								return PAGE_INDEX
  is												--| PAGE VALIDE QUI PORTE LE BLOC B DU DISQUE, 0 S'IL N'Y EN A PAS
    CD		: CACHE_DESC		renames C.all.O;
  begin
    for N in CD.PAG'range loop
      if not CD.PAG( N ).INVALID and then CD.PAG( N ).BLOC_DISQUE = B then
        return PAGE_INDEX( N );
      end if;
    end loop;
    return 0;

  end	CHERCHE;




	function			GETPAGE				( C   :BLOC_CACHE;
                                                                                  B :LOB )
								return CACHE_PAGE
  is												--| LOT 6H : LA PAGE DU BLOC B DU DISQUE, LU S'IL N'Y EST PAS.
    CD		: CACHE_DESC		renames C.all.O;						--| LA TRADUCTION DU BLOC DE FICHIER EST FAITE AVANT, PAR
    P		: constant PAGE_INDEX	:= CHERCHE( C, B );						--| L'APPELANT : PLUS D'APPEL IMBRIQUE ICI
    function DISK_BLOC_INPUT is new DEVICES.INPUT ( TYPES.DISK_BLOC );
  begin
    if P /= 0 then
      return CACHE_PAGE( P );
    end if;
    declare
      N		: constant CACHE_PAGE	:= GETNEWPAGE( C );
    begin
      CD.PAG( N ).BLK	:= DISK_BLOC_INPUT( VCB( CD.VOL ).HVOL.all.all.E.PERIPH, POSITIVE( B ) );
      CD.PAG( N ).BLOC_DISQUE := B;
      CD.PAG( N ).MODIFIED := FALSE;
      CD.PAG( N ).INVALID  := FALSE;
      return N;
    end;

  end	GETPAGE;
										pragma PAGE;



          procedure			FLUSH				( CACHE :BLOC_CACHE )
  is
    CD		: CACHE_DESC		renames CACHE.all.O;
  begin
    for N in CD.PAG'range loop
      if not CD.PAG( N ).INVALID and then CD.PAG( N ).MODIFIED then						--| TOUTES LES PAGES MODIFIEES
        WRITEBACK( CACHE, N );
        CD.PAG( N ).MODIFIED := FALSE;									--| ECRITE : PLUS A ECRIRE
      end if;
    end loop;

  end	FLUSH;








	function			INPUT				( FIL :FILE_TYPE;
								  POS :FLOB )
								return BLOC
  is
    CACHE		: BLOC_CACHE	:= VCB( FIL.VOL ).HVOL.all.all.E.CACHE;
    B		: constant LOB	:= FLOB_TO_LOB( FIL, POS );						--| LOT 6H : LE BLOC DU DISQUE D'ABORD (CETTE TRADUCTION PEUT
    CP		: CACHE_PAGE;									--| LIRE L'ARBRE DES EXTENSIONS PAR CE MEME CACHE)
    function TOBLOC is new UNCHECKED_CONVERSION( TYPES.DISK_BLOC, BLOC );					--| DANGEREUX !! A VOIR
  begin
    CP := GETPAGE( CACHE, B );
    return TOBLOC( CACHE.all.O.PAG( CP ).BLK );

  end	INPUT;




	procedure			OUTPUT				( FIL :FILE_TYPE;
								  POS :FLOB;
								  B   :BLOC )
  is
    CACHE		: BLOC_CACHE	 := VCB( FIL.VOL ).HVOL.all.all.E.CACHE;
    CD		: CACHE_DESC	renames CACHE.all.O;
    LB		: constant LOB	:= FLOB_TO_LOB( FIL, POS );						--| LOT 6H : LE BLOC DU DISQUE
    P		: PAGE_INDEX	:= CHERCHE( CACHE, LB );
    function TO_DISK_BLOC is new UNCHECKED_CONVERSION( BLOC, TYPES.DISK_BLOC );
  begin
    if P = 0 then
      P := PAGE_INDEX( GETNEWPAGE( CACHE ) );
    end if;
    CD.PAG( CACHE_PAGE( P ) ).BLK      := TO_DISK_BLOC( B );
    CD.PAG( CACHE_PAGE( P ) ).BLOC_DISQUE := LB;
    CD.PAG( CACHE_PAGE( P ) ).INVALID  := FALSE;
    CD.PAG( CACHE_PAGE( P ) ).MODIFIED := TRUE;

  end	OUTPUT;




	procedure			DESTROY				( CACHE :in out BLOC_CACHE )
  is
  begin
    FLUSH	    ( CACHE );
    DISPOS_PTR( CACHE );

  end	DESTROY;



end					CACHES;

--	1	2	3	4	5	6	7	8	9	10	11	12
