with text_io; use text_io;
separate( KALINDA.DRAW.IMPL )
--======================================================================================================================

		package body			STD_PROCS				is

--======================================================================================================================
   

--______________________________________________________________________________________________________________________

	procedure				STD_TEXT				( BYTE_COUNT :LONG;
									  TEXT_BUF :ADDRESS;
									  NUMER, DENOM :POINT ) is
  use FONTS;
  type CHAR_ARRAY		is array (1 .. BYTE_COUNT) of CHAR;
  THE_CHARS		: CHAR_ARRAY;			for THE_CHARS	 use at TEXT_BUF;
  THE_PORT		: GRAF_PORT	:= GET_PORT;
  PORT			: GRAF_REC	renames THE_PORT.all.all.O;
  FMOP			: FM_OUT_PTR	:= FM_SWAP_FONT ( (
         						FAMILY	=> PORT.TX_FONT,
               					SIZE	=> PORT.TX_SIZE,
               					FACE	=> PORT.TX_FACE,
               					NEED_BITS	=> TRUE,
               					DEVICE	=> 0,
         						NUMER	=> NUMER,
               					DENOM	=> DENOM
         						)
         		               		 );
  FR			: FONT_REC	renames FMOP.all.FNT_HDL.all.all;
      
begin
  for IC in 1 .. BYTE_COUNT loop
    declare
      C		: CHAR		:= THE_CHARS(IC);
      OFS		: SHORT		:= -1;
      STEP	: SHORT		:= -1;
      PS		: PEN_STATE	renames PORT.PN_STATE;
      CHAR_WID	: SHORT;
    begin
      if C >= FR.FIRST_CHAR and C <= FR.LAST_CHAR then							--| CARACTERE COUVERT PAR LA POLICE (UN CARACTERE HORS
        OFS  := SHORT( FR.OW_TABLE(C).OFFSET );								--| DES TABLES, COMME UNE FLECHE CHR(28), LEVAIT
        STEP := SHORT( FR.OW_TABLE(C).WIDTH );								--| CONSTRAINT_ERROR)
      end if;
      if (OFS = -1) and (STEP = -1) then								--| SYMBOLE MANQUANT : LE DERNIER DE LA POLICE
        C := FR.LAST_CHAR;
        OFS := SHORT( FR.OW_TABLE(C).OFFSET );
        STEP := SHORT( FR.OW_TABLE(C).WIDTH );
      end if;
            
      declare											--| LARGEUR DU GRAPHISME : JUSQU'AU SUIVANT QUI A UNE IMAGE,
        CS	:CHAR	:= C;									--| OU JUSQU'AU BOUT DE L'IMAGE POUR LE DERNIER (LA RECHERCHE
      begin											--| SORTAIT DE LA TABLE POUR LE SYMBOLE MANQUANT)
        loop
          if CS = FR.LAST_CHAR then
            CHAR_WID := SHORT( FR.BIT_IMAGE'LAST(2) ) - FR.LOC_TABLE( C );
            exit;
          end if;
          CS := CHAR'SUCC( CS );
          if FR.LOC_TABLE( CS ) /= -1 then
            CHAR_WID := SHORT( FR.LOC_TABLE( CS ) - FR.LOC_TABLE( C ) );
            exit;
          end if;
        end loop;
      end;
            
      declare
        LOC		: SHORT	:= FR.LOC_TABLE( C );
        HEI		: SHORT	:= FR.F_RECT_HEIGHT;
        TEST		: SHORT	:= FR.KERN_MAX;
        TEST2		: POINT	:= PS.PN_LOC;
        DST_TOP_LEFT	: POINT	:= PS.PN_LOC + (V => -FR.ASCENT, H =>FR.KERN_MAX + OFS );
        DST_BOT_RIGHT	: POINT	:= DST_TOP_LEFT + (V =>FR.F_RECT_HEIGHT, H =>CHAR_WID);
      begin
        COPY_BITS ( 
                     SRC_BITS	=> ( 
                     	BASE_ADDR	=> FR.BIT_IMAGE'ADDRESS,
                     	ROW_BYTES	=> (FR.BIT_IMAGE'LAST(2)+7) / 8,
                     	BOUNDS	=> ( ( 0, 0 ) ,
                     		( H =>FR.BIT_IMAGE'LAST(2), V =>FR.BIT_IMAGE'LAST(1) ) )
                     	),
                     DST_BITS	=> PORT.PORT_BITS,
                     SRC_RECT	=> ( (H=> LOC , V=> 0) , (H=> LOC+CHAR_WID , V=> HEI) ),
                     DST_RECT	=> ( DST_TOP_LEFT , DST_BOT_RIGHT ),
                     MODE	=> SRC_COPY,
                     MASK	=> null
                     );
      end;
      PS.PN_LOC.H := PS.PN_LOC.H + STEP; 
    end;
  end loop;

end	STD_TEXT;


--______________________________________________________________________________________________________________________

	function				STD_TX_MEAS			( BYTE_COUNT :LONG;
									  TEXT_BUF :ADDRESS;
									  NUMER, DENOM :POINT )
										return SHORT is
  use FONTS;
  type CHAR_ARRAY		is array (1 .. BYTE_COUNT) of CHAR;
  THE_CHARS		: CHAR_ARRAY;			for THE_CHARS use at TEXT_BUF;
  THE_PORT		: GRAF_PORT	:= GET_PORT;
  L			: SHORT		:= 0;
  
  FMOP		: FM_OUT_PTR	:= FM_SWAP_FONT ( (
         					FAMILY	=> THE_PORT.all.all.O.TX_FONT,
               				SIZE	=> THE_PORT.all.all.O.TX_SIZE,
               				FACE	=> THE_PORT.all.all.O.TX_FACE,
               				NEED_BITS	=> TRUE,
               				DEVICE	=> 0,
         					NUMER	=> NUMER,
               				DENOM	=> DENOM
         					)
				     );
  FR		: FONT_REC	renames FMOP.all.FNT_HDL.all.all;
begin
  for IC in 1..BYTE_COUNT loop
    declare
      C			: CHAR		:= THE_CHARS(IC);
      STEP		: SHORT		:= SHORT( FR.OW_TABLE(C).WIDTH );
    begin
      L := L + STEP;
    end;
  end loop;
  return L;

end	STD_TX_MEAS;


--______________________________________________________________________________________________________________________

	procedure			UNPROTECTED_FILL_RECT			( R :RECT; MO :PATTERN ) is	--| ECRITURE D'UN RECTANGLE A L'ECRAN SANS PROTECTION	

  THE_PORT	: GRAF_PORT	:= GET_PORT;
  PORT		: GRAF_REC	renames THE_PORT.all.all.O;
  HGI		: POINT		:= PORT.PORT_BITS.BOUNDS.TOP_LEFT;
  HG		: POINT		:= R.TOP_LEFT - HGI;
  BD		: POINT		:= R.BOT_RIGHT  - HGI;
begin
  HIDE_CURSOR;
  VIDEO_DRVR.WRITE_PAT_LINES( MO, HG, NV =>BD.V-HG.V, NH =>BD.H-HG.H, MODE =>PORT.PN_STATE.PN_MODE );
  SHOW_CURSOR;
end	UNPROTECTED_FILL_RECT;


--|-------------------------------------------------------------------------------------------
--|	PROCEDURE UNPROTECTED_FILL_CONVEX_POLYGON			
procedure UNPROTECTED_FILL_CONVEX_POLYGON ( POLY: POLY_HDL; M: PATTERN ) is					--| ECRITURE D'UN POLYGONE A L'ECRAN SANS PROTECTION D'ADRESSAGE	
      --  APT: APOINT; NBPTS
      --  IPT, IPTTOP, IPTBOT, MINTOP, MAXBOT: SHORT;
      --  ITOPEXTR1, ITOPEXTR2, INXTPT, TOPWIDTH, PTTOPH, PTTOPV, TEMP, DH1, DH2, DV1, DV2: S4;
      --  IPT1, IPT2, NBLIGNES: S4;
      --  FLATTOP, SENSHORAIRE: BOOLEAN;
      --    
      --  PROCEDURE LIGNESDEBALAYAGE (SENSHORAIRE: BOOLEAN; NBLIGNES: LONG);
      --    TYPE LIGNES = ARRAY[0..479] OF ARRAY[0..1] OF POINT;	--| ATTENTION MODIF 479 AU LIEU DE SCREENHEIGHT_	
      --    VAR IPT1, IPT2: S4; INVPENTE: REELFIXE;
      --    
      --    PROCEDURE BORNESLIGNES (PT1, PT2: POINT; GAUCHE: SHORT);
      --      DH, DV, VP: SHORT;
      --    BEGIN
      --      DV:= PT1.V - PT2.V;
      --      IF (DV <= 0) THEN GOTO FIN;
      --      DH:= PT1.H - PT2.H;
      --      INVPENTE:= DH / DV;
      --      VP:= PT1.V-MINTOP;
      --    END;
      --    
      begin
      ----| ECRIRE SUR LA PILE LES BORDS GAUCHES DES LIGNES DE BALAYAGE	
      --    IPT1:= ITOPEXTR1;				--| INDICE DE PARCOURS SUR L'EXTREMUM GAUCHE	
      --BORDSGAUCHES:
      --    LOOP
      --      IF (IPT1 /= IPTBOT) THEN
      --        IF (SENSHORAIRE) THEN IPT2:= (IPT1-1+NBPTS) MOD NBPTS
      --        ELSE IPT2:= (IPT1+1) MOD NBPTS;
      --        END IF;
      --        BORNESLIGNES( LIRE( POLY.DONNEES, IPT1 ), LIRE( POLY.DONNEES, IPT2 ), 0 );	--| POSITIONNER LES BORNES GAUCHES DE LIGNES DE BALAYAGE	
      --        IPT1:= IPT2;
      --      END LOOP;
      ----| ECRIRE SUR LA PILE LES BORDS DROITS DES LIGNES DE BALAYAGE	
      --      IPT1:= ITOPEXTR1;				--| INDICE DE PARCOURS SUR L'EXTREMUM DROIT	
      --    END IF;
      --
      --BORDSDROITS:
      --    IF (IPT1 /= IPTBOT) THEN
      --      IF (SENSHORAIRE) THEN IPT2:= (IPT1+1) MOD NBPTS ELSE IPT2:= (IPT1-1+NBPTS) MOD NBPTS;
      --      BORNESLIGNES( LIRE( POLY.DONNEES, IPT1 ), LIRE( POLY.DONNEES, IPT2 ), 1);	--| POSITIONNER LES BORNES DROITES DE LIGNES DE BALAYAGE	
      --    END IF;
      --
      --  FIN:
      --  END; END;
      --  
      --BEGIN
      --  NBPTS:= POLY.NB_POINTS;		--| NOMBRE DE POINTS DU POLYGONE	
      ----| TROUVER LES INDICES DES POINTS HAUT ET BAS DU POLYGONE	
      --  DECLARE
      --    P: POINT;
      --  BEGIN
      --    IPTTOP:= 0; IPTBOT:= 0;
      --    P:= LIRE( POLY.DONNEES, POLY.DONNEES'FIRST ); MINTOP:= P.V; MAXBOT:= P.V;	--| HYPOTHESE : LE POINT 0 EST HAUT ET BAS	
      --    FOR IPT IN POLY.DONNEES'FIRST+1..POLY.NB_POINTS LOOP
      --      P:= LIRE( POLY.DONNEES, IPT );			--| PARCOURIR LES AUTRES POINTS	
      --      IF (P.V < MINTOP) THEN MINTOP:= P.V; IPTTOP:= IPT;
      --      ELSIF (P.V > MAXBOT) THEN MAXBOT:= P.V; IPTBOT:= IPT;
      --      END IF;
      --    END LOOP;
      --  END;
      --  IF (MINTOP = MAXBOT) THEN RETURN; END IF;;	--| POLYGONE VIDE, TERMINER	
      --  --| TROUVER LE SECOND EXTREMUM DU BORD HAUT DANS LE SENS DE LA LISTE	
      --  ITOPEXTR2:= IPTTOP;
      --FINDTOPEXTR2:
      --  LOOP
      --    INXTPT:= (ITOPEXTR2 + 1) MOD NBPTS;
      --    EXIT WHEN (LIRE( POLY.DONNEES, INXTPT ).V /= MINTOP);
      --    ITOPEXTR2:= INXTPT;
      --  END LOOP;
      --
      --  --| TROUVER L'EXTREMUM DU BORD HAUT A REBOURS DE LISTE	
      --  ITOPEXTR1:= IPTTOP;				--| INDICE DE PARCOURS MIS SUR LE POINT HAUT REPERE (QUI N'EST PAS FORCEMENT L'EXTREMUM DU BORD HAUT)	
      --FINDTOPEXTR1:
      --  LOOP
      --    INXTPT:= (ITOPEXTR1 - 1 + NBPTS) MOD NBPTS;			--| INDICE DU POINT PRECEDENT AVEC BOUCLAGE EN DEBUT DE LISTE	
      --    EXIT WHEN (POLYPOINTS[INXTPT].V /= MINTOP);
      --    ITOPEXTR1:= INXTPT;				--| S'IL APPARTIENT AU BORD HAUT RECULER L'INDICE ET CONTINUER
      --  END LOOP;	
      --  
      --  TOPWIDTH:= LIRE( POLY.DONNEES, ITOPEXTR2 ).H - LIRE( POLY.DONNEES, ITOPEXTR1 ).H;	--| LONGUEUR DU BORD HAUT DANS LE SENS DE LA LISTE	
      --  FLATTOP:= TOPWIDTH /= 0;
      --
      --  SENSHORAIRE:= TRUE;				--| HYPOTHESE : LA LISTE REPRESENTE UN POLYGONE TOURNANT DANS LE SENS HORAIRE	
      --  IF (TOPWIDTH < 0) THEN				--| LA LISTE REPRESENTE EN FAIT UN POLYGONE ANTIHORAIRE	
      --    SENSHORAIRE:= FALSE;
      --    DECLARE TEMP: SHORT:= ITOPEXTR2; BEGIN ITOPEXTR2:= ITOPEXTR1; ITOPEXTR1:= TEMP; END;	--| L'EXTREMUM 1 EST A GAUCHE	
      --  ELSIF (TOPWIDTH = 0) THEN				--| LE HAUT EST POINTU	
      --    DECLARE
      --      PTSOMMET:	POINT	:= LIRE( POLY.DONNEES, IPTTOP );	--| PRENDRE LES COORDONNEES DU SOMMET POINTU
      --      DVDH_1, DVDH_2:	POINT;
      --    BEGIN
      --      DVDH_1:= LIRE( POLY.DONNEES, (IPTTOP-1+NBPTS) MOD NBPTS ) - PTTOP;	--| CALCULER LES DECALAGES AU POINT PRECEDENT DE LA LISTE	
      --      DVDH_2:= LIRE( POLY.DONNEES, (IPTTOP+1) MOD NBPTS ) - PTTOP;		--| CALCULER LES DECALAGES AU POINT SUIVANT DE LA LISTE	
      --      IF ((DVDH_2.H*DVDH_1.V < DVDH_1.H*DVDH_2.V)) THEN SENSHORAIRE:= FALSE; END IF;	--| LA COMPARAISON DES PENTES INDIQUE UN POLYGONE ANTIHORAIRE	
      --    END;
      --  END;
      --  LIGNESDEBALAYAGE (SENSHORAIRE, MAXBOT - MINTOP);
      --FIN:
  null;
end	UNPROTECTED_FILL_CONVEX_POLYGON;
	--------------------------------------------------------------------------------------------------------------


				--------------------
	procedure			UNPROTECTED_FILL_RGN			( R	:RGN_HDL;
									  MO	:PATTERN )	--| ECRITURE D'UNE REGION A L'ECRAN SANS PROTECTION D'ADRESSAGE (REGION EN COORDONNEES LOCALES DU PORT)	


is
  THE_PORT		: GRAF_PORT		:= GET_PORT;
  PORT			: GRAF_REC		renames THE_PORT.all.all.O;
  HG			: POINT			:= PORT.PORT_BITS.BOUNDS.TOP_LEFT;
begin
  if R.all.all.T'LENGTH = 0 and then not EMPTY_RECT( R.all.all.E ) then
    UNPROTECTED_FILL_RECT( R.all.all.E, MO ); 
    return;
  end if;
            
  declare
    SA			: SEGMENTS		renames R;
    SR			: SEGMENTS		:= RGNS.NEW_HANDLE( 512 );
    LQ			: SHORT;
    LA			: SHORT			:= POSITIVE_SHORT'FIRST + 1;
    LR, LP		: SHORT			:= POSITIVE_SHORT'FIRST;
    VD			: SHORT			:= SA.all.all.T( POSITIVE_SHORT'FIRST ) - HG.V;
    VF, HD, HF		: SHORT;
    M			: SHORT;
  begin
    HIDE_CURSOR;
--|	TOUT D'ABORD, RECOPIER LA PREMIERE LIGNE DE SEGMENTS	
    loop
      M := SA.all.all.T( LA ); LA := LA + 1; SR.all.all.T( LP ) := M; LP := LP + 1;
      exit when M = END_MARK;
    end loop;
    LQ := LP;
--|	ON A TROUVE LA LIGNE DE REGION SUIVANTE	
    loop
      M := SA.all.all.T( LA );									--| LIRE LA COORDONNEE V RELATIVE OU LA MARQUE DE LA LIGNE	
      exit when M = END_MARK;
      VF := M - HG.V; LA := LA + 1;									--| LIRE LA COORDONNEE V DE LA LIGNE	
      LP := LR;
      loop
        M := SR.all.all.T( LP ); LP := LP + 1;								--| LIRE LA SUITE DES DONNEES (COORDONNEE H OU MARQUE DE FIN DE LIGNE)	
        exit when M = END_MARK;									--| MARQUE DE FIN DE LIGNE	
        HD := M - HG.H; HF := SR.all.all.T( LP ) - HG.H; LP := LP + 1;					--| COORDONNEES HORIZONTALES DEBUT ET FIN ET METTRE EN COORDONNEES ECRAN	
        VIDEO_DRVR.WRITE_PAT_LINES( MO, (V =>VD, H =>HD), VF-VD, HF-HD, PORT.PN_STATE.PN_MODE );
      end loop;
      VD := VF;
      XOR_SEGMENTS_LIGNE( SR, SA, SR, LR, LA, LQ );							--| LIGNE COURANTE XOR LIGNE SUIVANTE DANS LIGNE CUMUL	
      loop M := SA.all.all.T( LA ); LA := LA + 1; 
        exit when M = END_MARK;
      end loop;											--| LIGNE SUIVANTE PASSEE PLUS LOIN	
      LP := LR;
      loop M := SR.all.all.T( LQ ); SR.all.all.T( LP ) := M; LQ := LQ + 1; LP := LP + 1;				--| RECOPIER LA LIGNE CUMUL DANS LA LIGNE COURANTE	
                  exit when M = END_MARK;
      end loop;
      LQ := LP;
    end loop;
    RGNS.DISPOS_HANDLE( SR );										--| LIBERER LE BLOC DE TRAVAIL	
  end;
  SHOW_CURSOR;

end	UNPROTECTED_FILL_RGN;
	--------------------------------------------------------------------------------------------------------------

				----------------
	procedure			DROITE_BRESENHAM			( PORT		:GRAF_REC;
								  INTER_RECT	:RECT;
								  IH, IB		:POINT;
								  DECALG, DECALD	:SHORT )
is
  MO			: PATTERN		:= PORT.PN_STATE.PN_PAT;
  SV, SH			: SHORT		:= 1;
  GRANDCOTE		: SHORT		:= IB.H - IH.H-1;						--| HYPOTHESE : LA DROITE EST PLUTOT HORIZONTALE
  PETITCOTE		: SHORT		:= IB.V - IH.V-1;						--| HYPOTHESE : LA DROITE EST PLUTOT HORIZONTALE
  DHPLAT, DHCRAN		: SHORT		:= SH;
  DVPLAT			: SHORT		:= 0;
  DVCRAN			: SHORT		:= SV;
  DIRH			: BOOLEAN		:= TRUE;
  ESCALIER, H, HM		: SHORT		:= IH.H;
  V			: SHORT		:= IH.V;
  HG			: POINT;
  DEBMARCHE, FINMARCHE	: SHORT;
begin
  HG := PORT.PORT_BITS.BOUNDS.TOP_LEFT;
  if GRANDCOTE < 0 then SH := -1; GRANDCOTE := -GRANDCOTE; end if;						--| PRENDRE LES VALEURS ABSOLUES DES COTES	
  if PETITCOTE < 0 then SV := -1; PETITCOTE := -PETITCOTE; end if;
  if GRANDCOTE < PETITCOTE then
    declare TEMP	: SHORT	:= GRANDCOTE; 
    begin GRANDCOTE := PETITCOTE; PETITCOTE := TEMP;
    end;
    DHPLAT := 0;
    DVPLAT := SV;
    DIRH   := FALSE;										--| DIRECTION PLUTOT VERTICALE	
  end if;
      
  ESCALIER:= GRANDCOTE / 2;										--| POUR L'ALGORITHME DE BRESENHAM	
      
  for IGRANDCOTE in 0 .. GRANDCOTE loop									--| BOUCLE DE TRACE DE LA DROITE	
    ESCALIER := ESCALIER + PETITCOTE;									--| CALCUL DE BRESENHAM	
    if ESCALIER >= GRANDCOTE then									--| ON DESCEND UNE MARCHE	
      if DIRH = TRUE then										--| DIRECTION PLUTOT HORIZONTALE,  ON DESCEND LA MARCHE VERTICALEMENT	
                  DEBMARCHE := HM - DECALG;
                  HM := H + DHCRAN;									--| DEBUT DE LA PROCHAINE MARCHE	
      else DEBMARCHE := H - DECALG;									--| DIRECTION PLUTOT VERTICALE
      end if;	
      if DEBMARCHE < INTER_RECT.TOP_LEFT.H then DEBMARCHE:= INTER_RECT.TOP_LEFT.H; end if;
      FINMARCHE := H + DECALD;
      if FINMARCHE > INTER_RECT.BOT_RIGHT.H then FINMARCHE := INTER_RECT.BOT_RIGHT.H; end if;
      VIDEO_DRVR.WRITE_PAT_LINES ( MO, (V =>V-HG.V, H =>DEBMARCHE-HG.H), 1, FINMARCHE-DEBMARCHE, PORT.PN_STATE.PN_MODE );
      H := H + DHCRAN; V := V + DVCRAN; ESCALIER := ESCALIER - GRANDCOTE;					--| AVANCER LES COORDONNEES DU POINT DE PLUME	
    else												--| ON FAIT UN PAS A PLAT	
      if DIRH = FALSE then										--| DIRECTION PLUTOT VERTICALE, LE PAS A PLAT CORRESPOND A UN CHANGEMENT DE V	
        DEBMARCHE := H - DECALG; 
        if DEBMARCHE < INTER_RECT.TOP_LEFT.H then DEBMARCHE := INTER_RECT.TOP_LEFT.H; end if;
          FINMARCHE := H + DECALD; 
          if FINMARCHE > INTER_RECT.BOT_RIGHT.H then FINMARCHE := INTER_RECT.BOT_RIGHT.H; end if;
          VIDEO_DRVR.WRITE_PAT_LINES ( MO, (V =>V-HG.V, H =>DEBMARCHE-HG.H), 1, FINMARCHE-DEBMARCHE, PORT.PN_STATE.PN_MODE );
          HM := H + DHPLAT;
      end if;
      H := H + DHPLAT; V := V + DVPLAT;
    end if;
  end loop;

end	DROITE_BRESENHAM;  -------------------------------------------------------------------------------------------

					-----------
	procedure				SAVE_IN_RGN		( PORT		:GRAF_REC;
								  DH, DV, H0, V0	:SHORT;
								  NEW_PT		:POINT )
is
  ABSDH, IH			: SHORT;
  P0, P1				: POINT;
  PENTE, HRF, INVPENTE, HRV		: FIXED;
begin
  if DH = 0 then return; end if;									--| UNE DROITE VERTICALE NE DONNE AUCUN SEGMENT DE REGION	
  if DV = 0 then											--| UNE DROITE HORIZONTALE DONNE UN SEUL SEGMENT DE REGION	
    DRAW_RGNS.AJOUTE_SEGMENT( PORT.PN_STATE.PN_LOC, NEW_PT );						--| AJOUTER LES DEUX EXTREMITES DU SEGMENT (L'ORDRE EST SANS IMPORTANCE, UN TRI EST FAIT PLUS TARD)	
  else
    if DH >= DV then										--| DROITE PLUTOT HORIZONTALE (DE 0 A 45¡)	
      PENTE := FIXED( DH ) / FIXED( DV );								--| VALEUR EN VIRGULE FIXE DONT ON PROGRESSE A CHAQUE CHANGEMENT DE COORDONNEE VERTICALE	
      P0.V  := V0; P0.H := H0; P1.V := P0.V;								--| POINT DE DEBUT ET COORDONNEE VERTICALE DU POINT DE FIN DE SEGMENT	
      HRF   := FIXED( P0.H ) + PENTE;									--| COORDONNEE HORIZONTALE EN VIRGULE FIXE DE LA PLUME	
      for NV in 1..DV loop										--| POUR CHAQUE VALEUR DE LA COORDONNEE VERTICALE	
        P1.H := SHORT( HRF ); DRAW_RGNS.AJOUTE_SEGMENT( P0, P1 );						--| COORDONNEE HORIZONTALE DU POINT DE FIN PAR TRONCATURE DE LA COORDONNEE EN VIRGULE FIXE, AJOUTER LE SEGMENT	
        P0.V := P0.V + 1; P0.H := P1.H; P1.V := P1.V + 1; HRF := HRF + PENTE;					--| PASSER A LA LIGNE SUIVANTE, DEPLACER LE POINT DE DEBUT DE SEGMENT, AUGMENTER LA COORDONNEE EN VIRGULE FIXE	
      end loop;
    else												--| LA DROITE EST PLUTOT VERTICALE	
      ABSDH := DH; IH := 1; 
      if DH < 0 then ABSDH := -ABSDH; IH := -IH; end if;
        INVPENTE := FIXED( DV ) / FIXED( ABSDH );								--| VALEUR EN VIRGULE FIXE DONT ON DESCEND A CHAQUE PROGESSION UNITAIRE DE LA COORDONNEE HORIZONTALE	
        P0.H     := H0; P1.H := P0.H + IH;								--| COORDONNEES HORIZONTALES DES POINTS DE SEGMENT	
        HRV      := FIXED( V0 ) + INVPENTE;								--| COORDONNEE HORIZONTALE EN VIRGULE FIXE DE LA PLUME	
      for NH in 1..ABSDH loop										--| POUR CHAQUE VALEUR DE LA COORDONNEE VERTICALE	
        P0.V := SHORT( HRV ); P1.V := P0.V;  DRAW_RGNS.AJOUTE_SEGMENT( P0, P1 );				--| COORDONNEE HORIZONTALE DU POINT DE FIN PAR TRONCATURE DE LA COORDONNEE EN VIRGULE FIXE, AJOUTER LE SEGMENT	
        P0.H := P0.H + 1; P1.H := P0.H + IH; HRV := HRV + INVPENTE;						--| PASSER A LA VALEUR DE H SUIVANTE, DEPLACER LE POINT DE DEBUT DE SEGMENT, AUGMENTER LA COORDONNEE EN VIRGULE FIXE	
      end loop;
    end if;											--| DROITE GENERALE, GENERER LES SEGMENTS HORIZONTAUX	
  end if;
end	SAVE_IN_RGN;  ------------------------------------------------------------------------------------------------


	procedure			STD_LINE				( NEW_PT :POINT )


is
  THE_PORT			: GRAF_PORT	:= GET_PORT;
  PORT				: GRAF_REC	renames THE_PORT.all.all.O;
  RGV				: RGN_HDL		:= PORT.VIS_RGN;
  RGD				: RGN_HDL		:= PORT.CLIP_RGN;
  LINERECT, INTER_RECT		: RECT;
  H0, H1, V0, V1, LT, LL,
  LB, LR, TEMP, DH, DV, PH, PV	: SHORT;								--| LES LIMITES DE LA DROITE A TRACER, TEMPORAIRE	
  IHOK, IBOK			: BOOLEAN;
  LEFTTEST, RIGHTTEST, OO,
  DELTAG, DELTAD			: SHORT;
  PENTE, INVPENTE, ELARGISSEMENT	: FIXED;
  IH, IB				: POINT;
      
begin
  V0 := PORT.PN_STATE.PN_LOC.V;	H0 := PORT.PN_STATE.PN_LOC.H;
  V1 := NEW_PT.V; 	H1 := NEW_PT.H;									--| COORDONNEES DE DEPART ET DE FIN DE LIGNE	
  if (V0 > V1) then TEMP:= V0; V0:= V1; V1:= TEMP; TEMP:= H0; H0:= H1; H1:= TEMP; end if;
  DV:= V1 - V0; DH:= H1 - H0;										--| DEPLACEMENTS V ET H DE LA PLUME	
  declare
    use PICTURES, POLYGONS;
  begin
    if PORT.PIC_SAVE /= null then null;									--| IL Y A UNE SAUVEGARDE DE PICT	
    end if;
         
    if PORT.POLY_SAVE /= null then null;								--| IL Y A UNE SAUVEGARDE DE POLYGONE	
    end if;
  end;
         
  declare use COLLECTEURS;
  begin
    if PORT.RGN_SAVE /= null then									--| IL Y A UNE SAUVEGARDE DE REGION
      SAVE_IN_RGN ( PORT, DH, DV, H0, V0, NEW_PT );	
    end if;
  end;
  if PORT.PN_VIS < 0 then
    PORT.PN_STATE.PN_LOC := NEW_PT; 
    return;
  end if;
      --|	TRACE EFFECTIF SI LA PLUME EST VISIBLE			  
  LT := V0; LL := H0; LB := V1; LR := H1;								--| VALEURS INITIALES DES PARAMETRES DU RECTANGLE ENGLOBANT LA DROITE	
  if LL > LR then TEMP := LL; LL := LR; LR := TEMP; end if;							--| ORDONNER AU BESOIN LE COUPLE DE VALEURS (LEFT,RIGHT)	
  LB         := LB + PORT.PN_STATE.PN_SIZE.V;
  LR         := LR + PORT.PN_STATE.PN_SIZE.H;								--| MAJORER LES COTES DU RECTANGLE DE LA TAILLE DE LA PLUME	
  LINERECT   := ( (V =>LT, H =>LL) , (V =>LB, H =>LR) );							--| PREPARER LE RECTANGLE ENGLOBANT LA DROITE	
      
  INTER_RECT := N_RECT_INTERSECT(    (	PORT.PORT_BITS.BOUNDS,
               			RGV.all.all.E,
               			RGD.all.all.E, 
               			PORT.PORT_RECT,
               			LINERECT	)
               	             );
  if EMPTY_RECT( INTER_RECT ) then									--| L'INTERSECTION EST VIDE, IL N'Y A RIEN A TRACER	
    PORT.PN_STATE.PN_LOC := NEW_PT; 
    return;
  end if;
--|	LA LIGNE SE REDUIT A UN RECTANGLE			
  if (DV = 0) or (DH = 0) then									--| DROITE HORIZONTALE OU VERTICALE
    declare
      TV	: LONG	:= RGV.all.all.T'LENGTH;
      TD	: LONG	:= RGD.all.all.T'LENGTH;
    begin	
      if (TV = 0) and then (TD = 0) then								--| LA VISIBILITE ET LA DECOUPE SONT RECTANGULAIRES	
        UNPROTECTED_FILL_RECT( INTER_RECT, PORT.PN_STATE.PN_PAT );						--| FAIRE REMPLIR LE RECTANGLE DE LA DROITE
      else	
        declare											--| MAIS CLIP OU VIS REGION GENERALE
          RCOPY		: RGN_HDL		:= NEW_RGN;						--| POUR OBTENIR UNE POIGNEE PAR COPIER	
        begin
          RECT_RGN( RCOPY, INTER_RECT );								--| RECOPIER LA REGION	
          if TV /= 0 then SECT_RGN( RCOPY, RGV, RCOPY ); end if;						--| SI LA REGION DE VISIBILITE EST GENERALE, AFFINER L'INTERSECTION	
          if TD /= 0 then SECT_RGN( RCOPY, RGD, RCOPY ); end if;						--| SI LA REGION DE DECOUPE EST GENERALE, AFFINER L'INTERSECTION	
          if not EMPTY_RGN( RCOPY ) then								--| TRACER EFFECTIVEMENT S'IL RESTE QUELQUE CHOSE
            UNPROTECTED_FILL_RGN( RCOPY, PORT.PN_STATE.PN_PAT );						--| FAIRE LE REMPLISSAGE
          end if;	
          RGNS.DISPOS_HANDLE( RCOPY );
        end;
      end if;
      PORT.PN_STATE.PN_LOC := NEW_PT; 
      return;
    end;
--|	LA LIGNE EST EN PENTE			
  else
    PENTE	:= FIXED( DV ) / FIXED( DH );									--| PENTE
    OO	:= SHORT( FIXED( V0 ) - ( PENTE * FIXED( H0 ) ) );						--| ORDONNEE A L ORIGINE
    IHOK	:= FALSE;
    IBOK	:= FALSE;
    LEFTTEST	:= INTER_RECT.TOP_LEFT.H - PORT.PN_STATE.PN_SIZE.H;					--| LA LIMITE GAUCHE DE TEST EST L'INTER_RECT.LEFT DECALE A GAUCHE	
    RIGHTTEST	:= INTER_RECT.BOT_RIGHT.H + PORT.PN_STATE.PN_SIZE.H;
    INVPENTE	:= FIXED(DH) / FIXED(DV);								--| INVERSE DE LA PENTE DE DROITE A TRACER	
    ELARGISSEMENT	:= INVPENTE * FIXED( PORT.PN_STATE.PN_SIZE.V-1 );						--| ELARGISSEMENT DU TRAIT DE SECTION DÛ A LA HAUTEUR DE PLUME	
    IH	:= (               H =>H0                     , V =>V0 );
    IB	:= ( H =>SHORT( FIXED( H1 ) + ELARGISSEMENT ) , V =>LB );						--| HYPOTHESE : LA DROITE EST CONTENUE DANS LE RECTANGLE INTERSECTION	
         
    if LT < INTER_RECT.TOP_LEFT.V then									--| LA DROITE FRANCHIT PEUT ETRE LE BORD HAUT, CHERCHER L'INTERSECTION	
      PH := SHORT( FIXED( INTER_RECT.TOP_LEFT.V-OO ) * INVPENTE );
      if (PH > LEFTTEST) and (PH < RIGHTTEST) then							--| COUPE LE BORD T EN I1.H, I1.V	
        IH   := ( H=> PH , V=> INTER_RECT.TOP_LEFT.V );
        IHOK := TRUE;
      end if;
    end if;
         
    if LB > INTER_RECT.BOT_RIGHT.V then									--| LA DROITE FRANCHIT PEUT ETRE LE BORD BAS, CHERCHER L'INTERSECTION	
      PH := SHORT( FIXED( INTER_RECT.BOT_RIGHT.V - OO ) * INVPENTE );
      if (PH > LEFTTEST) and (PH < RIGHTTEST) then							--| COUPE LE BORD T EN I1.H, I1.V	
        IB   := ( H =>PH , V =>INTER_RECT.BOT_RIGHT.V );
        IBOK := TRUE; 
        if IHOK then goto DECOUPEFAITE; end if;
      end if;
    end if;
         
    if LL < LEFTTEST then										--| LA DROITE COUPE PEUT ETRE LE BORD GAUCHE, CHERCHER L'INTERSECTION
      PV := SHORT( FIXED( LEFTTEST ) * PENTE ) + OO;
      if (PV > INTER_RECT.TOP_LEFT.V) and (PV < INTER_RECT.BOT_RIGHT.V) then					--| COUPE LE BORD L	
        if IHOK then
          IB   := ( H =>LEFTTEST , V =>PV ); 
          goto DECOUPEFAITE;
        else
          IH   := ( H =>LEFTTEST , V =>PV );
          IHOK := TRUE;
        end if;
      end if;
    end if;
         
    if LR > RIGHTTEST then										--| LA DROITE COUPE PEUT ETRE LE BORD DROIT, CHERCHER L'INTERSECTION
      PV := SHORT( FIXED( RIGHTTEST ) * PENTE ) + OO;
      if (PV > INTER_RECT.TOP_LEFT.V) and (PV < INTER_RECT.BOT_RIGHT.V) then					--| COUPE LE BORD L	
        if IHOK then IB.H := RIGHTTEST; IB.V := PV; 
          goto DECOUPEFAITE;
        else
          IH   := ( H =>RIGHTTEST , V =>PV );
          IHOK := TRUE;
        end if;
      end if;
    end if;
            
<<DECOUPEFAITE>>
    if INVPENTE > 0 then
      DELTAG := SHORT(ELARGISSEMENT);
      DELTAD := PORT.PN_STATE.PN_SIZE.H;
    else
      DELTAG := 0;
      DELTAD := SHORT( FIXED( PORT.PN_STATE.PN_SIZE.H ) - ELARGISSEMENT );
    end if;
         
    HIDE_CURSOR;
    DROITE_BRESENHAM( PORT, INTER_RECT, IH, IB, DELTAG, DELTAD );
    SHOW_CURSOR;											--| TRACER LA DROITE A L'ECRAN EN COORDONNEES ECRAN	
    goto UPDATEPENLOC;
  end if;
<<CASREGION>>
      
<<UPDATEPENLOC>>
  PORT.PN_STATE.PN_LOC := NEW_PT;

end	STD_LINE;  ---------------------------------------------------------------------------------------------------
   
   
	procedure				STD_RECT				( VERB	:GRAF_VERB;
									  R	:RECT )
is
  THE_PORT			: GRAF_PORT	:= GET_PORT;
  PORT				: GRAF_REC	renames THE_PORT.all.all.O;
  RGV				: RGN_HDL		:= PORT.VIS_RGN;
  RGD				: RGN_HDL		:= PORT.CLIP_RGN;
  MO				: PATTERN;
  INTER_RECT, INTERIEUR, RCOTE	: RECT;
  PTSUPL				: POINT;
  SIDETOP, SIDEBOTTOM,
  EPAISSEURLEFT, EPAISSEURRIGHT,
  EPAISSEURTOP, EPAISSEURBOTTOM	: SHORT;
  INTERRGN, RCOPY			: RGN_HDL;
  SAVEMODE			: TRANSFER_MODE;
      
  procedure RECT_CLIP is
  begin
    INTERRGN    := NEW_RGN;
    RECT_RGN    ( INTERRGN, R );									--| FAIRE UNE REGION POUR LE RECTANGLE A TRACER	
    RCOPY       := NEW_RGN;
    COPY_RGN    ( INTERRGN,  RCOPY );									--| RECOPIER LA REGION DU RECTANGLE  A TRACER	
    INSET_RGN   ( RCOPY,     PORT.PN_STATE.PN_SIZE );							--| ERODER LA REGION RECOPIEE DU RECTANGLE DE LA TAILLE DE PLUME	
    DIFF_RGN    ( INTERRGN,  RCOPY,  INTERRGN );								--| FAIRE LA DIFFERENCE POUR AVOIR LA REGION DU CADRE	
    RECT_RGN    ( RCOPY,     INTER_RECT );								--| METTRE RCOPY AU RECTANGLE INTERSECTION DE LA PREDECOUPE	
    SECT_RGN    ( INTERRGN,  RCOPY,  INTERRGN);								--| REDUIRE LE CADRE A LA PREDECOUPE	
    DISPOSE_RGN ( RCOPY );										--| PLUS BESOIN DE RCOPY	
    if RGV.all.all.T'LENGTH /= 0 then SECT_RGN( INTERRGN, RGV, INTERRGN ); end if;				--| SI LA REGION DE VISIBILITE EST GENERALE, AFFINER L'INTERSECTION	
    if RGD.all.all.T'LENGTH /= 0 then SECT_RGN( INTERRGN, RGD, INTERRGN ); end if;				--| SI LA REGION DE DECOUPE EST GENERALE, AFFINER L'INTERSECTION	
    if not EMPTY_RGN ( INTERRGN ) then									--| TRACER EFFECTIVEMENT S'IL RESTE QUELQUE CHOSE
      UNPROTECTED_FILL_RGN( INTERRGN,  PORT.PN_STATE.PN_PAT );						--| FAIRE LE REMPLISSAGE
    end if;	
    DISPOSE_RGN( INTERRGN );
  end RECT_CLIP;
      
  procedure ENCADREMENT is
  begin
    if RGV.all.all.T'LENGTH /= 0 then RECT_CLIP; return; end if;						--| LA VISRGN EST UNE REGION GENERALE	
    if RGD.all.all.T'LENGTH /= 0 then RECT_CLIP; return; end if;						--| LA CLIPRGN EST UNE REGION GENERALE	
         
    MO := PORT.PN_STATE.PN_PAT;
    if (   2*PORT.PN_STATE.PN_SIZE.H   >=   (INTER_RECT.BOT_RIGHT.H - INTER_RECT.TOP_LEFT.H)
       or  2*PORT.PN_STATE.PN_SIZE.V   >=   (INTER_RECT.BOT_RIGHT.V - INTER_RECT.TOP_LEFT.V)
       )
    then
      UNPROTECTED_FILL_RECT( INTER_RECT, MO );
    else
      INTERIEUR := R; INSET_RECT( INTERIEUR, PORT.PN_STATE.PN_SIZE );
            
      SIDETOP         := INTER_RECT.TOP_LEFT.V;
      EPAISSEURTOP    := INTERIEUR.TOP_LEFT.V - INTER_RECT.TOP_LEFT.V;
      if EPAISSEURTOP > 0 then
        RCOTE:= (    ( V=> INTER_RECT.TOP_LEFT.V, H=> INTER_RECT.TOP_LEFT.H ) ,
                     ( V=> INTERIEUR.TOP_LEFT.V, H=> INTER_RECT.BOT_RIGHT.H )
                );
        UNPROTECTED_FILL_RECT( RCOTE, MO ); SIDETOP := INTERIEUR.TOP_LEFT.V;
      end if;
            
      SIDEBOTTOM         := INTER_RECT.BOT_RIGHT.V;
      EPAISSEURBOTTOM    := INTER_RECT.BOT_RIGHT.V - INTERIEUR.BOT_RIGHT.V;
      if EPAISSEURBOTTOM > 0 then
        RCOTE := (   ( V =>INTERIEUR.BOT_RIGHT.V,  H =>INTER_RECT.TOP_LEFT.H  ),
                     ( V =>INTER_RECT.BOT_RIGHT.V, H =>INTER_RECT.BOT_RIGHT.H )
                 );
        UNPROTECTED_FILL_RECT( RCOTE, MO ); SIDEBOTTOM := INTERIEUR.BOT_RIGHT.V;
      end if;
            
      EPAISSEURLEFT    := INTERIEUR.TOP_LEFT.H - INTER_RECT.TOP_LEFT.H;
      if EPAISSEURLEFT > 0 then
        RCOTE := (   ( V =>SIDETOP,    H =>INTER_RECT.TOP_LEFT.H ),
                     ( V =>SIDEBOTTOM, H =>INTERIEUR.TOP_LEFT.H  )
                 );
        UNPROTECTED_FILL_RECT( RCOTE, MO );
      end if;
            
      EPAISSEURRIGHT := INTER_RECT.BOT_RIGHT.H - INTERIEUR.BOT_RIGHT.H;
      if EPAISSEURRIGHT > 0 then
        RCOTE := (   ( V =>SIDETOP,    H =>INTERIEUR.BOT_RIGHT.H  ),
                     ( V =>SIDEBOTTOM, H =>INTER_RECT.BOT_RIGHT.H )
                 );
        UNPROTECTED_FILL_RECT( RCOTE, MO );
      end if;
    end if;
  end ENCADREMENT;
      
  procedure GENERALCLIP is
  begin
    RCOPY   := NEW_RGN;
    RECT_RGN( RCOPY, INTER_RECT );									--| RECOPIER LA REGION	
    if RGV.all.all.T'LENGTH /= 0 then SECT_RGN( RCOPY, RGV, RCOPY ); end if;					--| SI LA REGION DE VISIBILITE EST GENERALE, AFFINER L'INTERSECTION	
    if RGD.all.all.T'LENGTH /= 0 then SECT_RGN( RCOPY, RGD, RCOPY ); end if;					--| SI LA REGION DE DECOUPE EST GENERALE, AFFINER L'INTERSECTION	
    if not EMPTY_RGN( RCOPY ) then UNPROTECTED_FILL_RGN( RCOPY, MO ); end if;
    DISPOSE_RGN( RCOPY );
    PORT.PN_STATE.PN_MODE := SAVEMODE;
  end GENERALCLIP;
      
begin
  if EMPTY_RECT( R ) then  return; end if;
            
  declare
            use PICTURES, POLYGONS;
  begin
    if PORT.PIC_SAVE /= null then null;									--| IL Y A UNE SAUVEGARDE DE PICT	
    end if;
    if PORT.POLY_SAVE /= null then null;								--| IL Y A UNE SAUVEGARDE DE POLYGONE	
    end if;
  end;
         
  declare use COLLECTEURS;
  begin
    if PORT.RGN_SAVE /= null and VERB = VFRAME then							--| LOT 6B : IL Y A UNE SAUVEGARDE DE REGION, ET C'EST UN CADRE
      PTSUPL	 := ( V =>R.TOP_LEFT.V ,  H =>R.BOT_RIGHT.H );
      AJOUTE_SEGMENT( R.TOP_LEFT, PTSUPL );
      PTSUPL         := ( V =>R.BOT_RIGHT.V , H =>R.TOP_LEFT.H  );
      AJOUTE_SEGMENT( PTSUPL, R.BOT_RIGHT );
    end if;
  end;
  if PORT.PN_VIS < 0 then return; end if;								--| LA PLUME N'EST PAS VISIBLE, TERMINER
      
  INTER_RECT := N_RECT_INTERSECT( (PORT.PORT_BITS.BOUNDS, RGV.all.all.E, RGD.all.all.E, PORT.PORT_RECT, R) );
      
  if EMPTY_RECT( INTER_RECT ) then return; end if;							--| L'INTERSECTION EST VIDE, IL N'Y A RIEN A TRACER	
      
  if VERB = VFRAME then ENCADREMENT; return; end if;
      
  SAVEMODE := PORT.PN_STATE.PN_MODE;
  if VERB = VFILL then PORT.PN_STATE.PN_MODE := SRC_COPY; MO := PORT.FILL_PAT;					--| POINTEUR SUR LE MOTIF DE REMPLISSAGE	
  elsif VERB = VPAINT then MO := PORT.PN_STATE.PN_PAT;							--| POINTEUR SUR LE MOTIF DE PLUME	
  elsif VERB = VERASE then PORT.PN_STATE.PN_MODE := SRC_COPY; MO := PORT.BK_PAT;				--| POINTEUR SUR LE MOTIF DE FOND	
  elsif VERB = VINVERT then PORT.PN_STATE.PN_MODE := SRC_XOR; MO := PAT_BLACK;
  end if;
  if RGV.all.all.T'LENGTH /= 0 then GENERALCLIP; return; end if;						--| SI LA REGION DE VISIBILITE EST GENERALE, AFFINER L'INTERSECTION	
  if RGD.all.all.T'LENGTH /= 0 then GENERALCLIP; return; end if;						--| SI LA REGION DE DECOUPE EST GENERALE, AFFINER L'INTERSECTION	

  UNPROTECTED_FILL_RECT( INTER_RECT, MO );
  PORT.PN_STATE.PN_MODE := SAVEMODE;

end	STD_RECT;
	--------------------------------------------------------------------------------------------------------------

					---------
	procedure				STD_RRECT				( VERB	:GRAF_VERB;
									  R	:RECT )
is
begin
  null;

end	STD_RRECT;
	--------------------------------------------------------------------------------------------------------------

					--------
	procedure				STD_OVAL				( VERB	:GRAF_VERB;
									  R	:RECT )

is
  A, B		: LONG		:= 10;
  X		: LONG;
  Y		: LONG;
begin

  declare
    A2		: constant LONG	:= A * A;
    B2		: constant LONG	:= B * B;
    ADFX		: constant LONG	:= 2 * B2;							--| COEFF DERIVEE PARTIELLE X
    ADFY		: constant LONG	:= 2 * A2;							--| COEFF DERIVEE PARTIELLE Y
  begin

SECTEUR_90_45:
    declare
      ZY		: LONG		:= B2 + ( A2 * ( 1- 4*B) - 2) / 4;					--| RESIDU ECART VERTICAL ELLIPSE / POINT MI PIXELS (X, Y-1/2) OU VALEUR DE DECISION DE MOUVEMENT
      VZYH	: LONG		:= 3 * B2;							--| VARIATION ZY A Y CONSTANT
      VZYV	: LONG		:= VZYH - ADFY * ( B-1 );						--| VARIATION ZY A Y -1
      VZYVLIM	: constant LONG	:= ADFX + VZYH;							--| PLUS GRANDE VARIATION ZY A Y-1 LIMITE DE SECTEUR
      DVZYH	: constant LONG	:= ADFX;
      DVZYV	: constant LONG	:= ADFX + ADFY;
    begin
      X := 0; Y := B;
      while VZYV < VZYVLIM loop									--| PREMIER SECTEUR OPPOSE DE LA DERIVEE X MOINDRE QUE OPPOSE DERIVEE Y
      -- SET PIX X Y
        X := X + 1;											--| AVANCER X DANS TOUS LES CAS DANS CE SECTEUR
        if ZY < 0 then										--| L ELLIPSE PASSE AU DESSUS DU POINT MI PIXEL : DEPLACEMENT HORIZONTAL Y CONSTANT
          ZY := ZY + VZYH;										--| RESIDU MIS A JOUR AVEC LA VARIATION Z A Y CONSTANT
          VZYV := VZYV + DVZYH;									--| VARIATION ZY MISE A JOUR AVEC SON INCREMENT A Y CONSTANT
        else											--| L ELLIPSE PASSE AU DESSOUS DU POINT MI PIXEL : DEPLACEMENT EN BIAIS Y-1
          ZY := ZY + VZYV;										--| RESIDU MIS A JOUR AVEC LA VARIATION ZY A Y-1
          VZYV := VZYV + DVZYV;									--| VARIATION ZY VERTICALE MISE A JOUR AVEC SON INCREMENT EN DEPLACEMENT Y
          Y := Y - 1;										--| DESCENDRE Y
        end if;
        VZYH := VZYH + ADFX;										--| DANS TOUS LES CAS VARIATION ZY HORIZONTALE MISE A JOUR AVEC SON INCREMENT EN DEPLACEMENT X
      end loop;
    end SECTEUR_90_45;

SECTEUR_0_45:
    declare
      ZX		: LONG		:= A2 + ( B2 * ( 1- 4*A) - 2) / 4;					--| RESIDU ECART HORIZONTAL ELLIPSE / POINT MI PIXELS (X, Y-1/2) OU VALEUR DE DECISION DE MOUVEMENT
      VZXV	: LONG		:= 3 * A2;							--| VARIATION ZX A Y CONSTANT
      VZXH	: LONG		:= VZXV - ADFX * ( A-1 );						--| VARIATION ZX A Y -1
      VZXHLIM	: constant LONG	:= ADFY + VZXV;							--| PLUS GRANDE VARIATION ZX A X-1 LIMITE DE SECTEUR
      DVZXH	: constant LONG	:= ADFY + ADFX;
      DVZXV	: constant LONG	:= ADFY;
    begin
      X := A; Y := 0;
      while VZXH < VZXHLIM loop
      -- SET PIX X Y
        Y := Y + 1;											--| MONTER Y DANS TOUS LES CAS DANS CE SECTEUR
        if ZX < 0 then										--| L ELLIPSE PASSE A DROITE DU POINT MI PIXEL : DEPLACEMENT HORIZONTAL Y CONSTANT
          ZX := ZX + VZXV;										--| RESIDU MIS A JOUR AVEC LA VARIATION ZX A X CONSTANT
          VZXH := VZXH + DVZXV;									--| VARIATION ZX MISE A JOUR AVEC SON INCREMENT A X CONSTANT
        else											--| L ELLIPSE PASSE A GAUCHE DU POINT MI PIXEL : DEPLACEMENT EN BIAIS X-1
          ZX := ZX + VZXH;										--| RESIDU MIS A JOUR AVEC LA VARIATION ZX A X-1
          VZXH := VZXH + DVZXH;									--| VARIATION ZX HORIZONTALE MISE A JOUR AVEC SON INCREMENT EN DEPLACEMENT X
          X := X - 1;										--| DESCENDRE X
        end if;
        VZXV := VZXV + ADFY;										--| DANS TOUS LES CAS VARIATION ZX VERTICALE MISE A JOUR AVEC SON INCREMENT EN DEPLACEMENT Y
      end loop;
    end SECTEUR_0_45;
  end;

end	STD_OVAL; 
	--------------------------------------------------------------------------------------------------------------


					-------
	procedure				STD_ARC				( VERB	:GRAF_VERB;
									  R	:RECT )
is
begin null;
end	STD_ARC; 
	--------------------------------------------------------------------------------------------------------------


					--------
	procedure				STD_POLY				( VERB	:GRAF_VERB;
									  POLY	:POLY_HDL )
is
begin null;
end	STD_POLY;
	--------------------------------------------------------------------------------------------------------------


					-------
	procedure				STD_RGN				( VERB	:GRAF_VERB;
									  RGN	:RGN_HDL )
is
  THE_PORT		: GRAF_PORT		:= GET_PORT;
  PORT			: GRAF_REC		renames THE_PORT.all.all.O;
  RGV			: RGN_HDL			renames PORT.VIS_RGN;
  RGD			: RGN_HDL			renames PORT.CLIP_RGN;
  MO			: PATTERN;
  INTER_RECT		: RECT;
  INTERRGN, RCOPY		: RGN_HDL;
  SAVEMODE		: TRANSFER_MODE;
      
  procedure FRAMEGENERAL is
  begin
    RCOPY     := NEW_RGN;
    COPY_RGN  ( RGN, RCOPY );										--| RECOPIER LA REGION	
    INSET_RGN ( RCOPY, PORT.PN_STATE.PN_SIZE );								--| ERODER LA REGION DE LA TAILLE DE PLUME	
    DIFF_RGN  ( RGN, RCOPY, RCOPY );									--| FAIRE LA DIFFERENCE	
    SECT_RGN  ( RCOPY, RGV, RCOPY );									--| RESTREINDRE A LA REGION DE VISIBILITE	
    SECT_RGN  ( RCOPY, RGD, RCOPY );									--| RESTREINDRE A LA REGION DE DECOUPE	
    if not EMPTY_RGN( RCOPY ) then									--| TRACER EFFECTIVEMENT S'IL RESTE QUELQUE CHOSE
      UNPROTECTED_FILL_RGN( RCOPY, PORT.PN_STATE.PN_PAT );							--| FAIRE LE REMPLISSAGE
    end if;
    DISPOSE_RGN( RCOPY );
  end FRAMEGENERAL;
      
  procedure ENCADREMENT is
  begin
    if RGN.all.all.T'LENGTH /= 0 then FRAMEGENERAL; return; end if;						--| CAS SIMPLE DE LA REGION A TRACER RECTANGULAIRE	
    if RGV.all.all.T'LENGTH /= 0 then FRAMEGENERAL; return; end if;						--| SI LA REGION DE VISIBILITE EST GENERALE, ENCADREMENT GENERAL	
    if RGD.all.all.T'LENGTH /= 0 then FRAMEGENERAL; return; end if;						--| SI LA REGION DE DECOUPE EST GENERALE, ENCADREMENT GENERAL	
    FRAME_RECT ( RGN.all.all.E );
  end;

begin
  if EMPTY_RGN( RGN ) then  return; end if;
  declare
    use PICTURES, POLYGONS;
  begin
    if PORT.PIC_SAVE /= null then null;									--| IL Y A UNE SAUVEGARDE DE PICT	
    end if;
    if PORT.POLY_SAVE /= null then null;								--| IL Y A UNE SAUVEGARDE DE POLYGONE	
    end if;
  end;
  declare use COLLECTEURS;
  begin
    if PORT.RGN_SAVE /= null then null;									--| IL Y A UNE SAUVEGARDE DE REGION	
    end if;
  end;  
  if PORT.PN_VIS < 0 then return; end if;								--| LA PLUME N'EST PAS VISIBLE, TERMINER	
      
  INTER_RECT := N_RECT_INTERSECT( (PORT.PORT_BITS.BOUNDS, RGV.all.all.E, RGD.all.all.E, PORT.PORT_RECT, RGN.all.all.E) ); --| AVEC LE CADRE DE LA REGION DE VISIBILITE : UNE VISRGN
												--| RECTANGULAIRE (T'LENGTH = 0) ETAIT IGNOREE, ET UNE FENETRE
												--| ENTIEREMENT RECOUVERTE REMPLISSAIT SES REGIONS PAR-DESSUS
												--| CELLES DE DEVANT (L'ICONE GRISEE D'UN DOSSIER OUVERT, COMME
												--| STD_RECT LE FAISAIT DEJA)
      
  if EMPTY_RECT( INTER_RECT ) then return; end if;							--| L'INTERSECTION EST VIDE, IL N'Y A RIEN A TRACER	
      
  if VERB = VFRAME then ENCADREMENT; return; end if;
  SAVEMODE := PORT.PN_STATE.PN_MODE;
  if VERB = VFILL      then PORT.PN_STATE.PN_MODE := SRC_COPY; MO := PORT.FILL_PAT;				--| POINTEUR SUR LE MOTIF DE REMPLISSAGE	
  elsif VERB = VPAINT  then MO := PORT.PN_STATE.PN_PAT;							--| POINTEUR SUR LE MOTIF DE PLUME	
  elsif VERB = VERASE  then PORT.PN_STATE.PN_MODE := SRC_COPY; MO := PORT.BK_PAT;				--| POINTEUR SUR LE MOTIF DE FOND	
  elsif VERB = VINVERT then PORT.PN_STATE.PN_MODE := SRC_XOR; MO := PAT_BLACK;					--| POINTEUR SUR LE MOTIF NOIR POUR INVERSION PAR XOR	
  end if;
  if     RGN.all.all.T'LENGTH = 0
     and RGV.all.all.T'LENGTH = 0
     and RGD.all.all.T'LENGTH = 0
  then
    UNPROTECTED_FILL_RECT( INTER_RECT, MO );								--| CAS SIMPLE DE LA REGION A TRACER RECTANGULAIRE	
  else
    INTERRGN := NEW_RGN;										--| ALLOUER UNE REGION POUR LE CALCUL DE LA REGION INTERSECTION	
    RECT_RGN( INTERRGN, INTER_RECT );									--| INITIALISER A LA REGION CORRESPONDANT A INTER_RECT	
    if RGV.all.all.T'LENGTH /= 0 then SECT_RGN( INTERRGN, RGV, INTERRGN ); end if;				--| SI LA REGION DE VISIBILITE EST GENERALE, AFFINER L'INTERSECTION	
    if RGD.all.all.T'LENGTH /= 0 then SECT_RGN( INTERRGN, RGD, INTERRGN ); end if;				--| SI LA REGION DE DECOUPE EST GENERALE, AFFINER L'INTERSECTION	
    SECT_RGN( INTERRGN, RGN, INTERRGN );								--| ENFIN, CALCULER L'INTERSECTION SUR LA REGION A TRACER	
    if not EMPTY_RGN( INTERRGN ) then UNPROTECTED_FILL_RGN( INTERRGN, MO ); end if;				--| TRACER EFFECTIVEMENT S'IL RESTE QUELQUE CHOSE					--| FAIRE LE REMPLISSAGE	
    DISPOSE_RGN( INTERRGN );										--| LIBERER L'ESPACE DE LA REGION D'INTERSECTION	
  end if;
  PORT.PN_STATE.PN_MODE:= SAVEMODE;

end	STD_RGN;
	--------------------------------------------------------------------------------------------------------------


					--------
	procedure				STD_BITS			( SRC_BITS	:BIT_MAP;
								  DST_BITS	:in out BIT_MAP;
								  SRC_RECT, DST_RECT:RECT;
								  MODE		:TRANSFER_MODE;
								  MASKRGN		:RGN_HDL )
is
  THE_PORT			: GRAF_PORT	:= GET_PORT;
  PORT				: GRAF_REC	renames THE_PORT.all.all.O;
  RGV				: RGN_HDL		renames PORT.VIS_RGN;
  RGD				: RGN_HDL		renames PORT.CLIP_RGN;
  SRCHEI, SRCWID, DSTHEI, DSTWID	: SHORT;
  LHSRC, LVSRC, LHDST, LVDST, DH, DV	: SHORT;
  TRSFHEI, TRSFWID			: SHORT;
  CHANGEECHELLE			: BOOLEAN;
  HEIRATIO, WIDRATIO		: FIXED;
  INTER_RECTS, INTER_RECTD, SRCSCALEDDST: RECT;
  HG_DST				: POINT;
  HG_SRC				: POINT;
  DVDH_SRC, DVDH_DST		: POINT;
         
  procedure SCALE_RECT_INTER_D ( R :RECT ) is
  begin null;
  end SCALE_RECT_INTER_D;
      
begin
      
  SRCHEI := SRC_RECT.BOT_RIGHT.V - SRC_RECT.TOP_LEFT.V;
  DSTHEI := DST_RECT.BOT_RIGHT.V - DST_RECT.TOP_LEFT.V;							--| HAUTEURS SOURCE ET DESTINATION	
  SRCWID := SRC_RECT.BOT_RIGHT.H - SRC_RECT.TOP_LEFT.H;
  DSTWID := DST_RECT.BOT_RIGHT.H - DST_RECT.TOP_LEFT.H;							--| LARGEURS SOURCE ET DESTINATION	
  CHANGEECHELLE := ( (SRCHEI /= DSTHEI) or (SRCWID /= DSTWID) );

					--|	CALCULER L'INTERSECTION DESTINATION	

  declare
    RECTDST_BITS		: RECT	:= DST_BITS.BOUNDS;
  begin
    HG_DST        := DST_BITS.BOUNDS.TOP_LEFT;
    INTER_RECTD   := N_RECT_INTERSECT (	( DST_RECT,							--| RECTANGLE DESTINATION
                  			  RECTDST_BITS,							--| CADRE IMAGE DESTINATION
                 			  RGV.all.all.E,							--| RECTANGLE DE VISIBILITE
                  			  RGD.all.all.E,							--| RECTANGLE DE DECOUPE
                  			  PORT.PORT_RECT )							--| RECTANGLE DU PORT
                  			);
  end;
  if RGNS."/=" ( MASKRGN , null ) then
    INTER_RECTD:= N_RECT_INTERSECT( (INTER_RECTD, MASKRGN.all.all.E) );
  end if;
  if EMPTY_RECT( INTER_RECTD ) then return; end if;							--| L'INTERSECTION EST VIDE, IL N'Y A RIEN A TRACER	

		--|	CALCULER LE RECTANGLE INTERSECTION DESTINATION REPORTE SUR LA SOURCE	

  SRCSCALEDDST := INTER_RECTD;									--| INITIALISER A INTER_RECTD LE RECTANGLE REPORTE SUR LA SOURCE (EVENTUELLEMENT MIS A L'ECHELLE)	
  if CHANGEECHELLE then SCALE_RECT_INTER_D( SRCSCALEDDST );							--| S'IL Y A EFFECTIVEMENT CHANGEMENT D'ECHELLE	
  else												--| IL N'Y A PAS DE FACTEUR D'ECHELLE ENTRE SOURCE ET DESTINATION	
    DV := SRC_RECT.TOP_LEFT.V - DST_RECT.TOP_LEFT.V;							--| DECALAGES DE REPORT SUR LA SOURCE
    DH := SRC_RECT.TOP_LEFT.H - DST_RECT.TOP_LEFT.H;	
    OFFSET_RECT( SRCSCALEDDST, (V =>DV, H =>DH) );
  end if;

--|	CALCULER L'INTERSECTION SOURCE

  declare
    RECTSRC_BITS		: RECT	:= SRC_BITS.BOUNDS;
  begin
    HG_SRC := SRC_BITS.BOUNDS.TOP_LEFT;
    INTER_RECTS := N_RECT_INTERSECT( (SRC_RECT, RECTSRC_BITS, SRCSCALEDDST) );					--| CALCULER L'INTERSECTION RECTANGULAIRE	
  end;
  if EMPTY_RECT( INTER_RECTS ) then return; end if;							--| L'INTERSECTION EST VIDE, IL N'Y A RIEN A TRACER	
      
  if CHANGEECHELLE then goto SCALING; end if;

  DVDH_SRC := INTER_RECTS.TOP_LEFT - HG_SRC;
  DVDH_DST := INTER_RECTD.TOP_LEFT - HG_DST;
      
  LHSRC := INTER_RECTS.BOT_RIGHT.H - INTER_RECTS.TOP_LEFT.H;
  LVSRC := INTER_RECTS.BOT_RIGHT.V - INTER_RECTS.TOP_LEFT.V;
  LHDST := INTER_RECTD.BOT_RIGHT.H - INTER_RECTD.TOP_LEFT.H;
  LVDST := INTER_RECTD.BOT_RIGHT.V - INTER_RECTD.TOP_LEFT.V;
      
  TRSFHEI := LVSRC; 
  if LVDST < TRSFHEI then TRSFHEI := LVDST; end if;
  TRSFWID := LHSRC; 
  if LHDST < TRSFWID then TRSFWID := LHDST; end if;
  if (TRSFHEI <= 0) or (TRSFWID <= 0) then  return; end if;
      
  if DST_BITS.BASE_ADDR = NULL_ADDRESS then								--| DESTINATION ECRAN
    if SRC_BITS.BASE_ADDR = NULL_ADDRESS then								--| SOURCE ECRAN
      HIDE_CURSOR;
      VIDEO_DRVR.TRANSFER_LINES( DVDH_SRC, DVDH_DST, TRSFHEI, TRSFWID, MODE );
      SHOW_CURSOR;
    else												--| SOURCE MEMOIRE
            
      declare											--| IL Y A UNE REGION COMPLEXE DE DECOUPE OU DE VISIBILITE	
        INTERRGN		: RGN_HDL		:= NEW_RGN;
      begin
        RECT_RGN( INTERRGN, INTER_RECTD );
        if ( (RGV.all.all.T'LENGTH /= 0) or (RGD.all.all.T'LENGTH /= 0) ) then
          if RGV.all.all.T'LENGTH /= 0 then SECT_RGN( INTERRGN, RGV, INTERRGN ); end if;
          if RGD.all.all.T'LENGTH /= 0 then SECT_RGN( INTERRGN, RGD, INTERRGN ); end if;
        end if;
                  
        if not EMPTY_RGN( INTERRGN ) then
          if INTERRGN.all.all.T'LENGTH = 0 then								--| L'INTERSECTION EST RECTANGULAIRE	
                     
            HIDE_CURSOR;
            VIDEO_DRVR.WRITE_LINES( SRC_BITS, DVDH_SRC, DVDH_DST, TRSFHEI, TRSFWID, MODE );
            SHOW_CURSOR;
                     
          else											--| IL Y A UNE REGION COMPLEXE DE DECOUPE OU DE VISIBILITE	
            null;
                        -- TRANSFERT_RGN_MASQUE_NON_PROTEGE ( INTERRGN, TOOL_UTILS.PAT_WHITE, SRC_BITS, SRC_BITS, SRC_RECT, DST_RECT );
          end if;
        end if;
        DISPOSE_RGN( INTERRGN );
      end;
               
    end if;
  else												--| DESTINATION MEMOIRE	
    if SRC_BITS.BASE_ADDR = NULL_ADDRESS then								--| SOURCE ECRAN	
      HIDE_CURSOR;
      VIDEO_DRVR.READ_LINES( DST_BITS, DVDH_SRC, DVDH_DST, TRSFHEI, TRSFWID );
      SHOW_CURSOR;
    else												--| SOURCE MEMOIRE	
      for I in 1..TRSFHEI loop
               --        COPIERDESUS( ASRC, ADST, TRSFWID );
        DVDH_SRC.V := DVDH_SRC.V + 1; DVDH_DST.V:= DVDH_DST.V + 1;	
      end loop;
    end if;
  end if;
  return;
      
<<SCALING>>
  HEIRATIO := FIXED( SRCHEI ) / FIXED( DSTHEI );
  WIDRATIO := FIXED( SRCHEI ) / FIXED( DSTHEI );

end	STD_BITS;
	--------------------------------------------------------------------------------------------------------------


					-----------
	procedure				STD_COMMENT			( KIND, DATASIZE	:LONG;
									  DATAHANDLE	:HDL )
is
begin null;

end	STD_COMMENT;
	--------------------------------------------------------------------------------------------------------------


					-----------
	procedure				STD_GET_PIC			( ADATA		:PTR;
									  BYTECOUNT	:LONG )
is
begin null;

end	STD_GET_PIC;
	--------------------------------------------------------------------------------------------------------------


					-----------
	procedure				STD_PUT_PIC			( ADATA		:PTR;
									  BYTECOUNT	:LONG )
is
begin null;

end	STD_PUT_PIC;
	--------------------------------------------------------------------------------------------------------------


--======================================================================================================================
end	STD_PROCS;
