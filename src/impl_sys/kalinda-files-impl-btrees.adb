
separate ( KALINDA.FILES.IMPL )
--======================================================================================================================


		package body		BTREES			is


--======================================================================================================================


				------
	procedure			BTOPEN			( T	:in out TREE;
							  VOL	:VOLUME )
  is
    IDX		: OFILE		:= ALLOCENQUEUEFCB( VOL ).IDX;
    VO		: VOLS.OBJET	renames VCB( VOL ).HVOL.all.all;
    VH		: VOL_HDR		renames VO.E;
    FC		: FCB		renames VO.T( IDX );
  begin
    T.FIL:= (VOL, IDX);										--| FILETYPE DU FICHIER ARBRE
    FC := (											--| ALLOUER ET REMPLIR LE FCB
	NEXT		=> VH.OPENFILES,								--| POUR LE CHAINAGE
	VOL		=> VOL,									--| VOLUME SUPPORT
	DATAFORK		=> TRUE,									--| NATURE DATA OU RESOURCE
	IOWNER		=> 0,									--| ID DU PARENT
	IFIL		=> 1,									--| ID DE FICHIER
	FLAGS		=> (others=> FALSE),							--| PAS DE CARACTERE SPECIAL
	NAM		=> (0, (others=>' ')),							--| LE NOM SIMPLE
	LEOF		=> LONG( T.NBUSEDBLOCS ) * TYPES.DISK_BLOC'LENGTH,				--| FIN LOGIQUE AU NB DE BLOCS UTILISES
	PEOF		=> LONG( T.NBBLOCS )     * TYPES.DISK_BLOC'LENGTH,				--| FIN PHYSIQUE AU NB DE BLOCS DISPONIBLES
	MARK		=> 0,									--| MARQUE AU DEBUT
	ALLOC		=> T.ALLOC,								--| REPORTER AU FICHIER LE CLUMP DU VOLUME
	EXT		=> T.XTT,									--| LE TRIPLET INITIAL D'EXTENSIONS
	SHARED_STATUS	=> NO,
	MODE		=> INOUT_FILE,								--| MODE D'OUVERTURE ADA
	NAME		=> null,									--| NOM DE FICHIER COMPLET AVEC CHEMIN
	FORM		=> null									--| OPTIONS EVENTUELLES
	);
    VH.OPENFILES := IDX;
  end	BTOPEN;
	--------------------------------------------------------------------------------------------------------------


				-------
	procedure			BTFLUSH			( T :TREE )
  is
    VR		: VCB_REC			renames VCB( T.FIL.VOL );
    VH		: VOL_HDR			renames VR.HVOL.all.all.E;
    C		: CACHES.BLOC_CACHE		:= VH.CACHE;
  begin
    CACHES.FLUSH( CACHE => C, FIL => T.FIL );
    DSK_VOL_INFO_OUTPUT( VH.PERIPH, 3, VR.DSK_INFO );
  end	BTFLUSH;
	--------------------------------------------------------------------------------------------------------------


				-------
	procedure			BTCLOSE			( T :in out TREE )
  is
  begin
    BTFLUSH( T );
    DEQUEUE_FREE_FCB( T.FIL );
  end	BTCLOSE;
	--------------------------------------------------------------------------------------------------------------


--|---------------------------------------------------------------------------------------------------------------------
--|	MANIPULATION DES CLES ET ENREGISTREMENTS
--|---------------------------------------------------------------------------------------------------------------------

  function  NODE_INPUT	is new CACHES.INPUT ( NODE );
  procedure NODE_OUTPUT	is new CACHES.OUTPUT( NODE );

	--------------------------------------------------------------------------------------------------------------


				-----------------
	function			NUMBERBEFOREEQUAL		( N	:NODE;
							  KEY	:KEY_TYPE )
							  return ELTCOUNT
  is
    NE		: ELTCOUNT	:= N.NUMELT;
  begin												--| LES CLES SONT CROISSANTES EN MONTANT DANS LE TABLEAU ET ON CHERCHE LA PLUS GRANDE <= A CELLE DE RECHERCHE
    if N.KIND = STEM then
      loop											--| COMPTER LE NOMBRE DE TIGES DE CLES <= A CELLE DE RECHERCHE
        exit when N.PTR( NE ).KEY <= KEY;
        NE:= NE - 1;
      end loop;
    else
      loop											--| COMPTER LE NOMBRE DE TIGES DE CLES <= A CELLE DE RECHERCHE
        exit when N.REC( NE ).KEY <= KEY;
        NE:= NE - 1;
      end loop;
    end if;
    return NE;
  end	NUMBERBEFOREEQUAL;
	--------------------------------------------------------------------------------------------------------------


				-----------
	procedure			GET_BT_NODE		( F	:FILE_TYPE;
							  TR	:in out TREE;
							  NN	:out NODENUM )
   is												--| DONNE LE No D'UN NOEUD LIBRE (RECYCLE OU 
    FC		: FCB		renames VCB( F.VOL ).HVOL.all.all.T( F.IDX );
    ROOT_NODE	: NODE		:= NODE_INPUT( F, FLOB( TR.BTROOT ) );					--| PRENDRE LE NOEUD RACINE DONT LE CHAMP NEXT CONTIENT UN No DE BLOC LIBRE (LES LIBRES SONT CHAINES PAR CE CHAMP)
    FREE_NODEPTR	: NODEPTR		:= ROOT_NODE.PREC;							--| CHAMP "PREC" DE LA RACINE UTILISE COMME DEBUT DE LISTE DES RECYCLES

  begin
    if FREE_NODEPTR /= 0 then										--| IL Y A UN NOEUD RECYCLE DISPONIBLE
      declare
        FN	: NODE	:= NODE_INPUT( F, FLOB( FREE_NODEPTR ) );					--| RAMENER LE BLOC RECYCLE
      begin
        ROOT_NODE.PREC := FN.NEXT;									--| NUMERO DU SUIVANT RECYCLE (OU 0) DANS LE NEXT DE LA RACINE
        TR.NBUSEDBLOCS := TR.NBUSEDBLOCS + 1;								--| UN AUTRE BLOC EST UTILISE
        NN             := FREE_NODEPTR;									--| No DU BLOC PRIS
      end;
    else												--| PAS DE NOEUD LIBERE, PRENDRE APRES LA FIN LOGIQUE
      if TR.NBUSEDBLOCS >= TR.NBBLOCS then								--| IL NE RESTE PLUS DE BLOCS LIBRE
        declare 
          SIZE	: LONG	:= TYPES.DISK_BLOC'SIZE / STORAGE_UNIT;						--| TAILLE D'UN NOUVEAU BLOC
        begin
          SYNC_ALLOCATE( F, POSITIVE( SIZE ) );								--| DEMANDE UN NOUVEAU BLOC
          TR.NBBLOCS:= FLOB_OFS( FC.PEOF / SIZE );							--| CHANGEMENT DU NOMBRE TOTAL DE BLOCS
        end;
    end if;

    FC.LEOF        := FC.LEOF + TYPES.DISK_BLOC'LENGTH;							--| REPOSITIONNER LA FIN LOGIQUE
    TR.NBUSEDBLOCS := TR.NBUSEDBLOCS + 1;								--| UN NOUVEAU BLOC UTILISE
    NN             := NODENUM( TR.NBUSEDBLOCS );								--| CE DERNIER DONNE SON NUMERO
    end if;
  end	GET_BT_NODE;
	--------------------------------------------------------------------------------------------------------------


				-----------
	procedure			DEL_BT_NODE		( TR :in out TREE;
							  NN :NODENUM )
  is
    F		: FILE_TYPE	:= TR.FIL;
    FC		: FCB		renames VCB( F.VOL ).HVOL.all.all.T( F.IDX );
    N		: NODE		:= NODE_INPUT( F, FLOB ( NN ) );					--| AMENER LE BLOC A LIBERER (IL PEUT Y AVOIR DES OPERATIONS A FAIRE AVEC)
  begin
    case N.KIND is
    when STEM =>											--| POUR UN NOEUD TIGE, RIEN A FAIRE
      null;
    when LEAF =>											--| POUR UN NOEUD FEUILLE, IL FAUT DESENCHAINER LE BLOC DE SES PRECEDENT ET SUIVANT

      if N.PREC /= 0 then
        declare
          NP	: NODE		:= NODE_INPUT( F, FLOB ( N.PREC ) );
        begin
          NP.NEXT := N.NEXT;
          NODE_OUTPUT( F, FLOB( N.PREC ), NP );
        end;
      end if;

      if N.NEXT /= 0 then
        declare
          NS	: NODE		:= NODE_INPUT( F, FLOB( N.NEXT ) );
        begin
          NS.PREC := N.PREC;
          NODE_OUTPUT ( F, FLOB( N.NEXT ), NS );
        end;
      end if;

    when others =>
      null;--    RAISE INTERNALEXCEPTION;
    end case;

    declare
      ROOT_NODE		: NODE		:= NODE_INPUT( F, FLOB( TR.BTROOT ) );				--| PRENDRE LE NOEUD RACINE DONT LE CHAMP NEXT CONTIENT UN No DE BLOC LIBRE (LES LIBRES SONT CHAINES PAR CE CHAMP)
      FREE_NODEPTR		: NODEPTR		:= ROOT_NODE.PREC;						--| CHAMP "NEXT" DE LA RACINE
      FN			: NODE( FREE );								--| UN NOEUD LIBRE PROPREMENT INITIALISE
    begin
      FN.NEXT        := FREE_NODEPTR;									--| LE METTRE EN TETE DE LISTE DES RECYCLES
      ROOT_NODE.PREC := NN;										--| LA RACINE POINTE LE RECYCLE
      TR.NBUSEDBLOCS := TR.NBUSEDBLOCS - 1;								--| UN BLOC DE MOINS UTILISE
      NODE_OUTPUT( F, FLOB( NN ), FN );									--| SORTIR LE BLOC RECYCLE
      NODE_OUTPUT( F, FLOB( TR.BTROOT ), ROOT_NODE );							--| REECRIRE LA RACINE
    end;
  end	DEL_BT_NODE;
	--------------------------------------------------------------------------------------------------------------


				------------------
	procedure			DESCENTE_INSERTION		( NN	:in out NODENUM;
							  TR	:in out TREE;
							  FEUIL	:LEAFELT;
							  INDIC	:in out INDICATION;
							  INSERTUP:out STEMELT )
  is
    N		: NODE		:= NODE_INPUT( TR.FIL, FLOB( NN ) );
    ELTBEFORE	: LEAFELTNUM	:= NUMBERBEFOREEQUAL( N, FEUIL.KEY );					--| NE PEUT JAMAIS ETRE NUL (IL Y A UNE CLE MINIMALE DANS L'ARBRE)
  begin
    case N.KIND is

    when STEM =>											--| ON EST DESCENDU DANS UN NOEUD INTERMEDIAIRE
      declare
        INSERTTIGE	: STEMELT;									--| EVENTUELLE TIGE POUR UN BLOC AJOUTE (SUITE A UNE INSERTION DEBORDANTE CAUSE D'UNE PARTITION)
      begin
        DESCENTE_INSERTION( N.PTR( ELTBEFORE ).DAT, TR, FEUIL, INDIC, INSERTTIGE );				--| DESCENDRE DANS LA TIGE DE CE NIVEAU AU NIVEAU INFERIEUR

--|------------ REMONTEE
        if INDIC = INSERT then									--| A LA REMONTEE ON A UNE INSERTION A FAIRE

          if N.NUMELT < STEMELTCOUNT'LAST								--| IL RESTE UNE PLACE
          then
            N.PTR( ELTBEFORE+2 .. N.NUMELT+1 ) := N.PTR( ELTBEFORE+1 .. N.NUMELT );				--| RECOPIER LES RECS PLUS LOIN
            N.PTR( ELTBEFORE+1 ) := INSERTTIGE;
            N.NUMELT := N.NUMELT + 1;
            NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
            INDIC := NEANT;										--| RIEN A FAIRE AU DESSUS
          else											--| PAS DE PLACE POUR INSERER
            declare
              NNEWN		: NODENUM;
              NEWN		: NODE( STEM );								--| NOEUD A PREPARER
              NCOPY		: ELTCOUNT	:= N.NUMELT - ELTBEFORE;					--| NOMBRE DE RECS A DEPLACER
            begin
              GET_BT_NODE( TR.FIL, TR, NNEWN );								--| OBTENIR UN No DE BLOC FICHIER
              NEWN.NUMELT   := NCOPY + 1;								--| NOMBRE D'ELEMENTS DANS LE NOUVEAU NOEUD
              NEWN.PTR( 1 ) := INSERTTIGE;								--| METTRE LA FEUILLE DANS LE NOUVEAU NOEUD
              NEWN.PTR( 2 .. NCOPY+1 ) := N.PTR( ELTBEFORE+1 .. N.NUMELT );					--| RECOPIER LES RECS POST INSERTION DANS LE NOEUD SUIVANT

              N.NUMELT := N.NUMELT - NCOPY;								--| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
              INSERTUP := ( FEUIL.KEY, NNEWN );								--| TIGE A INSERER EN REMONTANT
              NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );							--| ECRIRE LE NOEUD
            end;
          end if;

        end if;
      end;

    when LEAF =>											--| ON EST ARRIVE DANS UN NOEUD FEUILLE
      if N.NUMELT < LEAFELTCOUNT'LAST then								--| IL RESTE UNE PLACE
        N.REC( ELTBEFORE+2 .. N.NUMELT+1 ) := N.REC( ELTBEFORE+1 .. N.NUMELT );					--| RECOPIER LES RECS PLUS LOIN
        N.REC( ELTBEFORE+1 ) := FEUIL;
        N.NUMELT := N.NUMELT + 1;
        INDIC    := NEANT;										--| RIEN A FAIRE AU DESSUS
        NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
      else											--| PAS DE PLACE POUR INSERER
        declare
          NNEWN	: NODENUM;
          NEWN	: NODE( LEAF );									--| NOEUD A PREPARER
          NCOPY	: ELTCOUNT		:= N.NUMELT - ELTBEFORE;					--| NOMBRE DE RECS A DEPLACER
        begin
          GET_BT_NODE ( TR.FIL, TR, NNEWN );								--| OBTENIR UN No DE BLOC FICHIER
          NEWN.REC( 1 ) := FEUIL;									--| METTRE LA FEUILLE DANS LE NOUVEAU NOEUD
          NEWN.REC( 2 .. NCOPY+1 ) := N.REC( ELTBEFORE+1 .. N.NUMELT );					--| RECOPIER LES RECS POST INSERTION DANS LE NOEUD SUIVANT
          NEWN.NUMELT := NCOPY + 1;									--| NOMBRE D'ELEMENTS DANS LE NOUVEAU NOEUD
          NEWN.PREC   := NN;										--| CHAINER
          NEWN.NEXT   := N.NEXT;
          NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );							--| ECRIRE LE NUVEAU NOEUD

          N.NUMELT := N.NUMELT - NCOPY;									--| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
          N.NEXT   := NNEWN;										--| CHAINER
          INSERTUP := ( FEUIL.KEY, NNEWN );								--| TIGE A INSERER EN REMONTANT
          NODE_OUTPUT( TR.FIL, FLOB( NN ), N );								--| ECRIRE LE NOEUD NN (MODIFIE EN CHAINAGE)
        end;
      end if;

    when others =>
      null;--    RAISE INTERNALEXCEPTION;
    end case;
  end	DESCENTE_INSERTION;
	--------------------------------------------------------------------------------------------------------------


				-----
	procedure			BTADD			( T	:in out TREE;
							  KEY	:KEY_TYPE;
							  DATA	:NODEDATA )
  is
    INDIC		: INDICATION	:= INSERT;
    TIGEREMONTEE	: STEMELT;
  begin
    DESCENTE_INSERTION ( T.BTROOT, T, (KEY, DATA), INDIC, TIGEREMONTEE );
    if INDIC = INSERT then
      declare
        NNEWN	: NODENUM;
        NEWN	: NODE( STEM );									--| NOEUD A PREPARER
        N		: NODE		:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );				--| NOEUD RACINE ACTUEL (POUR PRENDRE LA CLE 1)
        KEY	: KEY_TYPE;
      begin
        GET_BT_NODE( T.FIL, T, NNEWN );									--| OBTENIR UN No DE BLOC FICHIER
        if N.KIND = STEM then
          KEY := N.PTR( 1 ).KEY;									--| PREMIERE CLE DE LA RACINE ACTUELLE
        else
          KEY := N.REC( 1 ).KEY;
        end if;
        NEWN.PTR( 1 ) := ( KEY, T.BTROOT );								--| LA REINSERER
        NEWN.PTR( 2 ) := TIGEREMONTEE;									--| TIGE REMONTEE DE L'INSERTION
        NEWN.NUMELT   := 2;										--| NOMBRE D'ELEMENTS DANS LE NOUVEAU NOEUD
        NODE_OUTPUT( T.FIL, FLOB( NNEWN ), NEWN );							--| ECRIRE LE NOEUD

        T.BTROOT := NNEWN;										--| MENTIONNER COMME NOUVELLE RACINE
      end;
    end if;
  end	BTADD;
	--------------------------------------------------------------------------------------------------------------


				------
	procedure			BTFIND			( T	:TREE;
							  KEY	:KEY_TYPE;
							  TROUVEE :out KEY_TYPE;
							  DATA	:out NODEDATA )
  is
    N	: NODE	:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );						--| LE NOEUD RACINE
  begin

STEM_DESCENT:
    while N.KIND = STEM loop										--| POUR TOUS LES NOEUDS TIGES (FAIRE LA DESCENTE)
SEARCH_INFEQ:
      for NT in reverse 1..N.NUMELT loop								--| PARCOURIR LES ENREGISTREMENTS TIGES EN DESCENDANT LES CLES
        if N.PTR( NT ).KEY <= KEY then									--| A LA PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE, DESCENDRE
          N := NODE_INPUT( T.FIL, FLOB( N.PTR( NT ).DAT ) );						--| POURSUIVRE LA RECHERCHE DANS CE NOEUD
          exit SEARCH_INFEQ;
        end if;
      end loop SEARCH_INFEQ;
    end loop STEM_DESCENT;										--| ON EST SUR UN NOEUD FEUILLE

SEARCH_LEAF:
    for NT in reverse 1..N.NUMELT loop									--| PARCOURIR LES ENREGISTREMENTS FEUILLES EN DESCENDANT LES CLES
      if N.REC( NT ).KEY <= KEY then									--| LA CLE DE FEUILLE EST <= A LA CLE DE RECHERCHE
        exit when EXACTFIND and then not (N.REC( NT ).KEY = KEY);						--| EXCEPTION SI L'ON DOIT TROUVER EXACTEMENT LA FEUILLE ET QU'IL N'Y A PAS EGALITE DES CLES (CAS DU CATALOGUE)
        TROUVEE := N.REC( NT ).KEY;
        DATA    := N.REC( NT ).DAT;
        return;											--| RENDRE CE QUI A ETE TROUVE
      end if;
    end loop SEARCH_LEAF;

    raise LEAFNOTFOUND;										--| EXCEPTION SI L'ELEMENT EST INTROUVABLE
  end	BTFIND;
	--------------------------------------------------------------------------------------------------------------


				--------
	procedure			BTMODIFY			( T	:in out TREE;
							  KEY	:KEY_TYPE;
							  DATA	:NODEDATA	)
  is
    N	: NODE		:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );					--| LE NOEUD RACINE
    NN	: NODENUM;
  begin

STEM_DESCENT:
    while N.KIND = STEM loop										--| POUR TOUS LES NOEUDS TIGES (FAIRE LA DESCENTE)
SEARCH_INFEQ:
      for NT in reverse 1..N.NUMELT loop								--| PARCOURIR LES ENREGISTREMENTS TIGES EN DESCENDANT LES CLES
        if N.PTR( NT ).KEY <= KEY then									--| A LA PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE, DESCENDRE
          NN := N.PTR( NT ).DAT;									--| CONSERVER LE NUMERO DE NOEUD (POUR LA REECRITURE DE FEUILLE)
          N  := NODE_INPUT( T.FIL, FLOB( NN ) );								--| POURSUIVRE LA RECHERCHE DANS CE NOEUD
          exit SEARCH_INFEQ;
        end if;
      end loop SEARCH_INFEQ;
    end loop STEM_DESCENT;

SEARCH_MODIFY_LEAF:											--| ON EST SUR UN NOEUD FEUILLE
    for NT in reverse 1..N.NUMELT loop									--| PARCOURIR LES ENREGISTREMENTS FEUILLES EN DESCENDANT LES CLES
      if N.REC( NT ).KEY <= KEY then									--| LA CLE DE FEUILLE EST <= A LA CLE DE RECHERCHE
        if N.REC( NT ).KEY = KEY then									--| SI EGALITE
          N.REC( NT ) := (KEY, DATA);									--| METTRE L'ELEMENT MODIFIE
          NODE_OUTPUT( T.FIL, FLOB( NN ), N );								--| ECRIRE LE NOEUD
	return;
        else
          raise LEAFNOTFOUND;										--| EXCEPTION ON DOIT TROUVER EXACTEMENT L'ELEMENT)
        end if;
      end if;
    end loop SEARCH_MODIFY_LEAF;

    raise LEAFNOTFOUND;										--| AUCUNE FEUILLE DE CLE <= A LA CLE DE RECHERCHE N'A PU ETRE TROUVEE
  end	BTMODIFY;
	--------------------------------------------------------------------------------------------------------------


				--------
	procedure			BTDELETE			( T	:in out TREE;
							  KEY	:KEY_TYPE )
  is
  --|-----------------------------------------------------------------------------------------------

    procedure DESCENTE_DELETION	( NN, NNA		:NODENUM;
				  TR		:in out TREE;
				  KEYD, KEYA	:in out KEY_TYPE;
				  INDIC		:in out INDICATION;
				  INDICA		:out INDICATION )
    is
      N		: NODE		:= NODE_INPUT( TR.FIL, FLOB ( NN ) );
      ELTBEFORE	: LEAFELTNUM	:= NUMBERBEFOREEQUAL( N, KEY );
      APPARIE	: LEAFELTNUM;
    begin
      case N.KIND is
      when STEM =>											--| ON EST DESCENDU DANS UN NOEUD INTERMEDIAIRE
        if ELTBEFORE < N.NUMELT then
          APPARIE := ELTBEFORE + 1;
        else
          APPARIE := ELTBEFORE - 1;
        end if;
        DESCENTE_DELETION( N.PTR( ELTBEFORE ).DAT, N.PTR( APPARIE ).DAT, TR, KEYD, KEYA, INDIC, INDICA );		--| DESCENDRE DANS LA TIGE DE CE NIVEAU AU NIVEAU INFERIEUR

--|------------ REMONTEE
        case INDICA is										--| S'OCCUPER D'ABORD DU PTR DE L'APPARIE AVANT QU'IL NE BOUGE EVENTUELLEMENT
        when NEANT =>
          null;
        when MODIF =>
          N.PTR( APPARIE ).KEY := KEYA;									--| REMPLACER SA CLE SI DEMANDE
        when others =>
          raise INTERNALEXCEPTION;									--| L'APPARIE NE PEUT QU'ETRE MODIFIE (JAMAIS DETRUIT)
        end case;


        case INDIC is										--| S'OCCUPER ENSUITE DU PTR DU DESCENDU
        when NEANT =>
          null;

        when MODIF =>
          N.PTR( ELTBEFORE ).KEY := KEYD;								--| MODIFIER LA CLE SI SEULE MODIF DEMANDEE
          if ELTBEFORE > 1 then
            INDIC := NEANT;
          end if;

        when DELETE =>										--| CAS OÙ LE DESCENDU A ETE DETRUIT PAR REGROUPEMENT
          N.NUMELT := N.NUMELT - 1;
          if N.NUMELT > N.PTR'LAST / 2 then								--| IL RESTE PLUS DE LA MOITIE DES PTR
            N.PTR( ELTBEFORE..N.NUMELT ) := N.PTR( ELTBEFORE+1..N.NUMELT+1 );					--| RECOPIER EN ECRASANT LE DETRUIT
            if ELTBEFORE = 1 then
              INDIC := MODIF;
              KEYD:= N.PTR( 1 ).KEY;									--| LE PREMIER PTR A ETE ENLEVE (LA CLE AU DESSUS CHANGE)
            else
              INDIC := NEANT;
            end if;
          else											--| IL RESTE MOINS DE LA MOITIE DES PTR
            declare
              NA	:NODE	:= NODE_INPUT( TR.FIL, FLOB( NNA ) );
            begin
              if NA.NUMELT < N.PTR'LAST - N.NUMELT then							--| LE REGROUPEMENT EST POSSSIBLE
                NA.PTR( 1..NA.NUMELT+N.NUMELT )
		   := N.PTR(    1  .. ELTBEFORE-1 )
		      & N.PTR(  ELTBEFORE+1 .. N.NUMELT+1 )
		      & NA.PTR( 1 .. NA.NUMELT );
                INDICA := MODIF;
                KEYA   := NA.PTR(1).KEY;
                INDIC  := DELETE;
                DEL_BT_NODE( TR , NN );									--| LIBERER LE NN
              else											--| IL FAUT REEQUILIBRER
                N.PTR( 1 .. N.NUMELT ) := N.PTR( 1 .. ELTBEFORE-1 ) & N.PTR( ELTBEFORE+1 .. N.NUMELT+1 );
                declare
                  DEPLAC	: STEMELTCOUNT	:= (NA.NUMELT - N.NUMELT) / 2;
                begin
                  if DEPLAC > 0 then
                    N.PTR ( N.NUMELT+1 .. N.NUMELT  + DEPLAC ) := NA.PTR( 1        .. DEPLAC );
                    NA.PTR( 1          .. NA.NUMELT - DEPLAC ) := NA.PTR( 1+DEPLAC .. NA.NUMELT );
                    N.NUMELT  := N.NUMELT  + DEPLAC;
                    NA.NUMELT := NA.NUMELT - DEPLAC;
                    INDICA    := MODIF;
                    KEYA      := NA.PTR( 1 ).KEY;
                  else
                    INDICA := NEANT;
                  end if;
                end;
                if ELTBEFORE = 1 then
                  INDIC := MODIF;
                  KEYD  := N.PTR( 1 ).KEY;
                else
                  INDIC := NEANT;
                end if;
              end if;
            end;
          end if;

        when others =>
          raise INTERNALEXCEPTION;									--| PAS DE INSERT !
        end case;

      when LEAF =>											--| ON EST ARRIVE DANS UN NOEUD FEUILLE
        N.NUMELT := N.NUMELT - 1;
        if N.NUMELT > N.REC'LAST / 2 then								--| IL RESTE PLUS DE LA MOITIE DES REC
          N.REC( ELTBEFORE .. N.NUMELT ) := N.REC( ELTBEFORE+1 .. N.NUMELT+1 );					--| RECOPIER EN ECRASANT LE DETRUIT
          if ELTBEFORE = 1 then
            INDIC := MODIF;
            KEYD  := N.REC( 1 ).KEY;									--| LE PREMIER PTR A ETE ENLEVE (LA CLE AU DESSUS CHANGE)
          else
            INDIC := NEANT;
          end if;
          INDICA := NEANT;
        else											--| IL RESTE MOINS DE LA MOITIE DES PTR
          declare
            NA	:NODE	:= NODE_INPUT( TR.FIL, FLOB( NNA ) );
          begin
            if NA.NUMELT < N.REC'LAST - N.NUMELT then							--| LE REGROUPEMENT EST POSSIBLE
              if N.NEXT = NNA then
                NA.REC(1..NA.NUMELT+N.NUMELT)
		   :=   N.REC( 1           .. ELTBEFORE-1 )
		      & N.REC( ELTBEFORE+1 .. N.NUMELT+1  )
		      & NA.REC( 1          .. NA.NUMELT   );
                INDICA := MODIF;
                KEYA   := NA.REC( 1 ).KEY;
              else
                NA.REC( NA.NUMELT+1            .. NA.NUMELT+N.NUMELT )
		   :=   N.REC( 1           .. ELTBEFORE-1 )
		      & N.REC( ELTBEFORE+1 .. N.NUMELT+1  );
                INDICA := NEANT;
              end if;
              NA.NUMELT := NA.NUMELT + N.NUMELT;
              INDIC     := DELETE;
              DEL_BT_NODE( TR , NN );									--| LIBERER LE NN
              NODE_OUTPUT( TR.FIL, FLOB( NNA ), NA );							--| ECRIRE LE NOEUD APPARIE
            else											--| IL FAUT REEQUILIBRER
              N.REC( 1 .. N.NUMELT ) := N.REC( 1 .. ELTBEFORE-1) & N.REC( ELTBEFORE+1 .. N.NUMELT+1 );
              declare
                DEPLAC	: LEAFELTCOUNT	:= (NA.NUMELT - N.NUMELT) / 2;
              begin
                if DEPLAC > 0 then									--| IL Y A UN DEPLACEMENT DE REEQUILIBRAGE
                  if N.NEXT = NNA then									--| ON RAMENE DU DEBUT DE L'APPARIE SUIVANT
                    N.REC(  N.NUMELT+1 .. N.NUMELT+DEPLAC ) := NA.REC( 1        .. DEPLAC    );
                    NA.REC( 1          .. NA.NUMELT-DEPLAC) := NA.REC( 1+DEPLAC .. NA.NUMELT );
                    INDICA := MODIF;
                    KEYA := NA.REC( 1 ).KEY;								--| LA CLE 1 DE L'APPARIE EST MODIFIEE
                    if ELTBEFORE = 1 then
                      INDIC := MODIF;
                      KEYD := N.REC( 1 ).KEY;								--| NE PAS OUBLIER LA MODIF EVENTUELLE DU DESCENDU
                    else
                      INDIC := NEANT;
                    end if;
                  else										--| ON AMENE DE LA FIN DE L'APPARIE AVANT
                    N.REC( 1 .. N.NUMELT+DEPLAC )
		       :=   NA.REC( NA.NUMELT-DEPLAC+1 .. NA.NUMELT )
		          & N.REC(  1                  .. N.NUMELT  );
                    INDIC  := MODIF;
                    KEYD   := N.REC( 1 ).KEY;								--| LA CLE 1 DU DESCENDU EST MODIFIEE
                    INDICA := NEANT;									--| LA CLE 1 DE L'APPARIE EST INCHANGEE
                  end if;
                  N.NUMELT  := N.NUMELT + DEPLAC;
                  NA.NUMELT := NA.NUMELT - DEPLAC;
                  NODE_OUTPUT( TR.FIL, FLOB( NNA ), NA );							--| ECRIRE LE NOEUD APPARIE
                else
                  INDICA := NEANT;									--| PAS DE DEPLACEMENT
                  if ELTBEFORE = 1 then
                    INDIC := MODIF;
                    KEYD  := N.REC( 1 ).KEY;
                  else
                    INDIC := NEANT;
                  end if;
                end if;
              end;
            end if;
          end;
        end if;
        NODE_OUTPUT( TR.FIL, FLOB( NN ), N );								--| ECRIRE LE NOEUD

      when others =>
        raise INTERNALEXCEPTION;
      end case;
    end	DESCENTE_DELETION;
	--------------------------------------------------------------------------------------------------------------

  begin -- BTDELETE
    declare
      N		: NODE		:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );				--| AMENER LE NOEUD RACINE (QUI EST UN CAS PARTICULIER)
      ELTBEFORE	: LEAFELTNUM	:= NUMBERBEFOREEQUAL( N, KEY );
      APPARIE	: LEAFELTNUM;
      INDIC	: INDICATION	:= DELETE;
      INDICA	: INDICATION;
      KEYD	: KEY_TYPE	:= KEY;
      KEYA	: KEY_TYPE;
      CHANGE	: BOOLEAN		:= FALSE;
    begin
      case N.KIND is
      when STEM =>											--| LE NOEUD RACINE EST UN INTERMEDIAIRE
        if ELTBEFORE < N.NUMELT then
          APPARIE := ELTBEFORE + 1;
        else
          APPARIE := ELTBEFORE - 1;
        end if;
        DESCENTE_DELETION( N.PTR( ELTBEFORE ).DAT, N.PTR( APPARIE ).DAT, T, KEYD, KEYA, INDIC, INDICA );		--| DESCENDRE DANS LA TIGE DE CE NIVEAU AU NIVEAU INFERIEUR

--|------------ REMONTEE
        case INDICA is										--| S'OCCUPER D'ABORD DU PTR DE L'APPARIE AVANT QU'IL NE BOUGE EVENTUELLEMENT
        when NEANT =>
          null;
        when MODIF =>
          N.PTR( APPARIE ).KEY := KEYA;
          CHANGE := TRUE;										--| REMPLACER SA CLE SI DEMANDE
        when others =>
          raise INTERNALEXCEPTION;									--| L'APPARIE NE PEUT QU'ETRE MODIFIE (JAMAIS DETRUIT)
        end case;

        case INDIC is										--| S'OCCUPER ENSUITE DU PTR DU DESCENDU
        when NEANT =>
          null;
        when MODIF =>										--| MODIFIER LA CLE SI SEULE MODIF DEMANDEE
          N.PTR( ELTBEFORE ).KEY := KEYD;
          CHANGE := TRUE;
        when DELETE =>										--| CAS OU LE DESCENDU A ETE DETRUIT PAR REGROUPEMENT
          if N.NUMELT > 2 then									--| IL Y A 3 OU PLUS PTR (IL EN RESTERA AU MOINS 2)
            if ELTBEFORE < N.NUMELT then								--| LE PTR DE L'APPARIE EST APRES CELUI DU DESCENDU
              N.PTR( ELTBEFORE .. N.NUMELT-1 ) := N.PTR( ELTBEFORE+1 .. N.NUMELT );				--| RECOPIER EN ECRASANT LE DETRUIT
            end if;
            N.NUMELT := N.NUMELT - 1;									--| UN ELEMENT DE MOINS
            CHANGE   := TRUE;
          else											--| IL Y A 2 PTR (IL EN RESTERAIT UN SEUL)
            T.BTROOT := N.PTR( APPARIE ).DAT;								--| METTRE LA RACINE SUR L'APPARIE CONSERVE
            DEL_BT_NODE( T , T.BTROOT );								--| LIBERER LA RACINE
          end if;
        when others =>
          raise INTERNALEXCEPTION;									--| PAS DE INSERT !
        end case;
        if CHANGE then
          NODE_OUTPUT( T.FIL, FLOB( T.BTROOT ), N );							--| ECRIRE LE NOEUD
        end if;
      when LEAF =>											--| LE NOEUD RACINE EST UN NOEUD FEUILLE
        N.REC( ELTBEFORE .. N.NUMELT-1 ) := N.REC( ELTBEFORE+1 .. N.NUMELT );					--| RECOPIER EN ECRASANT LE DETRUIT
        N.NUMELT := N.NUMELT - 1;									--| UN ELEMENT DE MOINS
        NODE_OUTPUT( T.FIL, FLOB( T.BTROOT ), N );							--| ECRIRE LE NOEUD
        CHANGE := TRUE;

      when others =>
        raise INTERNALEXCEPTION;									--| PAS DE NOEUD LIBRE !
      end case;
    end;
  end	BTDELETE;
	--------------------------------------------------------------------------------------------------------------

--|---------------------------------------------------------------------------------------------------------------------
end BTREES;
