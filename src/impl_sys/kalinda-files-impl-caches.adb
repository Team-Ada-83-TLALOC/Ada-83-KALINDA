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
        NDABLK    := XTT( IX-1 ).STARTALB + ALB_SIZ( XTT( IX-1 ).SIZE );					--| LE NUMERO DU DERNIER ABLOC EST DONNE (JAMAIS DE TRIPLET TOUT VIDE)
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

    if SITUE or not CONTINUER then									--| ARRET SI BLOC TROUVE OU AU DELA DE LA FIN DE FICHIER
      return;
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
    BLK_NUM		: POSITIVE;

  begin
    if CD.PAG (CP).FIL /= (0,1) then									--| ON A ECRIT SUR UN FICHIER
      BLK_NUM := POSITIVE( FLOB_TO_LOB( CD.PAG( CP ).FIL, CD.PAG( CP ).FLB ) );					--| TRADUIRE LE BLOC LOGIQUE EN PHYSIQUE
    else												--| UN FIL NULL SIGNIFIE UNE ECRITURE PHYSIQUE
      BLK_NUM := POSITIVE( CD.PAG( CP ).FLB );								--| LE BLOC PHYSIQUE EST DIRECTEMENT DISPONIBLE
    end if;

    DISK_BLOC_OUTPUT ( VCB( CD.VOL ).HVOL.all.all.E.PERIPH, BLK_NUM, CD.PAG(CP).BLK );

  end	WRITEBACK;




	function			GETNEWPAGE			( C :BLOC_CACHE )
								return CACHE_PAGE
  is
    CD		: CACHE_DESC		renames C.all.O;
    N		: CACHE_PAGE		:= CD.OLD;						--| PRENDRE LA QUEUE
  begin
    if N /= CD.RECENT then										--| LA QUEUE PASSE EN TETE (PREMIER ENTRE, PREMIER SORTI). LE
      CD.OLD                  := CACHE_PAGE( CD.PAG( N ).IPREC );						--| CHAINAGE N'ETAIT TENU QUE D'UN COTE : APRES 126 PAGES
      CD.PAG( CD.OLD ).INEXT  := 0;									--| NEUVES, LA QUEUE ATTEIGNAIT LA PAGE 1, DE PRECEDENT 0, ET
      CD.PAG( N ).IPREC       := 0;									--| CACHE_PAGE( 0 ) LEVAIT CONSTRAINT_ERROR
      CD.PAG( N ).INEXT       := PAGE_INDEX( CD.RECENT );
      CD.PAG( CD.RECENT ).IPREC := PAGE_INDEX( N );
      CD.RECENT               := N;
    end if;

    if CD.PAG( N ).INVALID then
      CD.PAG( N ).INVALID := FALSE;									--| VALIDER LA PAGE SI ELLE NE L'ETAIT PAS
    else												--| SI ELLE ETAIT VALIDE
      if CD.PAG( N ).MODIFIED then
        WRITEBACK( C, N );
        CD.PAG( N ).MODIFIED := FALSE;
      end if;
    end if;

    return N;

  end	GETNEWPAGE;




	function			CHERCHE				( C   :BLOC_CACHE;
								  FIL :FILE_TYPE;
								  B   :FLOB )
								return PAGE_INDEX
  is												--| PAGE VALIDE QUI PORTE LE BLOC B DU FICHIER FIL, 0 SINON
    CD		: CACHE_DESC		renames C.all.O;
  begin
    for N in CD.PAG'range loop
      if not CD.PAG( N ).INVALID and then CD.PAG( N ).FIL = FIL and then CD.PAG( N ).FLB = B then
        return PAGE_INDEX( N );
      end if;
    end loop;
    return 0;

  end	CHERCHE;




	function			GETPAGE				( C   :BLOC_CACHE;
								  FIL :FILE_TYPE;
								  B   :FLOB )
								return CACHE_PAGE
  is												--| LA TRADUCTION DU NUMERO DE BLOC ET LE RECYCLAGE D'UNE PAGE
    CD		: CACHE_DESC		renames C.all.O;						--| (QUI PEUT ECRIRE LA PAGE CHASSEE) PEUVENT LIRE L'ARBRE DES
    P		: PAGE_INDEX		:= CHERCHE( C, FIL, B );					--| EXTENSIONS, DONC REVENIR DANS GETPAGE : LE BLOC DEMANDE
  begin												--| PEUT AVOIR ETE CHARGE ENTRE-TEMPS, IL EST ALORS REPRIS
    if P /= 0 then											--| (SINON DEUX PAGES PORTAIENT LE MEME BLOC)
      return CACHE_PAGE( P );
    end if;

	READPAGE:
    declare
      function DISK_BLOC_INPUT is new DEVICES.INPUT ( TYPES.DISK_BLOC );
      BLK_NUM	: constant LOB		:= FLOB_TO_LOB( FIL, B );					--| TRADUIRE D'ABORD
      N		: constant CACHE_PAGE	:= GETNEWPAGE( C );						--| PUIS PRENDRE UNE PAGE
    begin
      P := CHERCHE( C, FIL, B );
      if P /= 0 then										--| CHARGE PAR UN APPEL IMBRIQUE : RENDRE LA PAGE PRISE
        CD.PAG( N ).INVALID := TRUE;
        return CACHE_PAGE( P );
      end if;
      CD.PAG( N ).FIL      := FIL;
      CD.PAG( N ).FLB      := B;
      CD.PAG( N ).MODIFIED := FALSE;
      CD.PAG( N ).BLK      := DISK_BLOC_INPUT( VCB( CD.VOL ).HVOL.all.all.E.PERIPH, POSITIVE( BLK_NUM ) );
      CD.PAG( N ).INVALID  := FALSE;
      return N;

    end READPAGE;

  end	GETPAGE;
										pragma PAGE;



	procedure			FLUSH				( CACHE :BLOC_CACHE;
								  FIL   :FILE_TYPE := (0,1) )
  is
    CD		: CACHE_DESC		renames CACHE.all.O;
  begin
    for N in CD.PAG'range loop
      if CD.PAG( N ).MODIFIED and then ( FIL = (0,1) or else CD.PAG( N ).FIL = FIL ) then				--| TOUTES LES PAGES MODIFIEES, OU CELLES DU FICHIER FIL
        WRITEBACK( CACHE, N );
        CD.PAG( N ).MODIFIED := FALSE;									--| ECRITE : PLUS A ECRIRE (ELLE ETAIT RE-ECRITE A CHAQUE FLUSH)
      end if;
    end loop;

  end	FLUSH;




	procedure			OUBLIE				( CACHE :BLOC_CACHE;
								  FIL   :FILE_TYPE )
  is												--| INVALIDER LES PAGES D'UN FICHIER FERME (APRES FLUSH) : LES
    CD		: CACHE_DESC		renames CACHE.all.O;					--| PAGES SONT REPEREES PAR LE FCB, QU'UN AUTRE FICHIER
  begin												--| REPRENDRA ; IL LIRAIT ALORS LES BLOCS DU PREMIER
    for N in CD.PAG'range loop
      if CD.PAG( N ).FIL = FIL then
        CD.PAG( N ).INVALID  := TRUE;
        CD.PAG( N ).MODIFIED := FALSE;
      end if;
    end loop;

  end	OUBLIE;




	function			INPUT				( FIL :FILE_TYPE;
								  POS :FLOB )
								return BLOC
  is
    CACHE		: BLOC_CACHE	:= VCB( FIL.VOL ).HVOL.all.all.E.CACHE;
    CP		: CACHE_PAGE;
    function TOBLOC is new UNCHECKED_CONVERSION( TYPES.DISK_BLOC, BLOC );					--| DANGEREUX !! A VOIR
  begin
    CP := GETPAGE( CACHE, FIL, POS );
    return TOBLOC( CACHE.all.O.PAG( CP ).BLK );

  end	INPUT;




	procedure			OUTPUT				( FIL :FILE_TYPE;
								  POS :FLOB;
								  B   :BLOC )
  is
    CACHE		: BLOC_CACHE	 := VCB( FIL.VOL ).HVOL.all.all.E.CACHE;
    CD		: CACHE_DESC	renames CACHE.all.O;
    CP		: CACHE_PAGE;
    function TO_DISK_BLOC is new UNCHECKED_CONVERSION( BLOC, TYPES.DISK_BLOC );

    P			: PAGE_INDEX		:= CHERCHE( CACHE, FIL, POS );			--| LE BLOC DE CE FICHIER (LA RECHERCHE NE COMPARAIT QUE LE
  begin												--| NUMERO DE BLOC : ECRIRE LE BLOC 1 D'UN ARBRE ECRASAIT LA
    if P = 0 then											--| PAGE DU BLOC 1 DE L'AUTRE, SANS L'ECRIRE)
      CP := GETNEWPAGE( CACHE );									--| PAGE NEUVE ; UN APPEL IMBRIQUE A PU CHARGER LE BLOC
      P  := CHERCHE( CACHE, FIL, POS );
      if P = 0 then
        P := PAGE_INDEX( CP );
      else
        CD.PAG( CP ).INVALID := TRUE;
      end if;
    end if;
    CD.PAG( CACHE_PAGE( P ) ).BLK      := TO_DISK_BLOC( B );
    CD.PAG( CACHE_PAGE( P ) ).FIL      := FIL;
    CD.PAG( CACHE_PAGE( P ) ).FLB      := POS;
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
