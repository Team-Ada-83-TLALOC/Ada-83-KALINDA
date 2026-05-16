
with UNCHECKED_CONVERSION;
with KALINDA;

separate( KALINDA.TOOL_UTILS )
--======================================================================================================================

		package body			IMPL			is

--======================================================================================================================
  use TYPES, MEMORY, DRAW;
				-- FIXED POINT ARITHMETIC

  function FIX_RATIO	( NUMER, DENOM :SHORT )					return FIXED;	--| (0)
  function FIX_MUL		( A, B :FIXED )						return FIXED;	--| (1)
  function FIX_ROUND	( X :FIXED )						return SHORT;	--| (2)

				-- STRING MANIPULATION

  function  NEW_STRING	( THE_STRING :STRING )					return STRING_HDL;	--| (3)
  procedure SET_STRING	( H :in out STRING_HDL; THE_STRING :STRING );					--| (4)
  function  GET_STRING	( STRING_ID :SHORT )					return STRING_HDL;	--| (5)
  procedure GET_IND_STRING	( STR_LIST_ID :SHORT; INDEX :SHORT; THE_STR :in out STR255 );			--| (6)

				-- BYTE MANIPULATION

  function  MUNGER		( STR :STRING_HDL; START_POS :POSITIVE;						--| (7)
 			  STR1 :STRING; S1 :POSITIVE; L1 :INTEGER;
 			  STR2 :STRING; S2 :POSITIVE; L2 :NATURAL )			return NATURAL;
 procedure PACK_BITS	( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT );				--| (8)
 procedure UNPACK_BITS	( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT );				--| (9)

				-- BIT MANIPULATION

 function  BIT_TST		( BYTE_PTR :PTR; BIT_NUM :LONG )				return BOOLEAN;	--| (10)
 procedure BIT_SET		( BYTE_PTR :PTR; BIT_NUM :LONG );						--| (11)
 procedure BIT_CLR		( BYTE_PTR :PTR; BIT_NUM :LONG );						--| (12)

				-- LOGICAL OPERATIONS

 function  BIT_AND		( VALUE1, VALUE2 :LONG )					return LONG;	--| (13)
 function  BIT_OR		( VALUE1, VALUE2 :LONG )					return LONG;	--| (14)
 function  BIT_XOR		( VALUE1, VALUE2 :LONG )					return LONG;	--| (15)
 function  BIT_NOT		( VALUE :LONG )						return LONG;	--| (16)
 function  BIT_SHIFT	( VALUE :LONG; COUNT :SHORT )					return LONG;	--| (17)

				-- OTHER OPERATIONS ON LONG INTEGERS

 function  HI_WORD		( X :LONG )						return SHORT;	--| (18)
 function  LO_WORD		( X :LONG )						return SHORT;	--| (19)
 procedure LONG_MUL		( A, B :LONG; DEST :out INT_64_BIT );						--| (20)

				-- GRAPHIC UTILITIES

 procedure SCREEN_RES	( SCRN_H_RES, SCRN_V_RES :out SHORT );						--| (21)
 function  GET_ICON		( ICON_ID :SHORT )						return ICON_HDL;	--| (22)
 procedure PLOT_ICON	( THE_RECT :RECT; THE_ICON :ICON_HDL );						--| (23)
 function  GET_PATTERN	( PAT_ID :SHORT )						return PAT_HDL;	--| (24)
 procedure GET_IND_PATTERN	( THE_PATTERN :out PATTERN; PAT_LIST_ID :SHORT; INDEX :SHORT );			--| (25)
 function  GET_CURSOR	( CURSOR_ID :SHORT )					return CURS_HDL;	--| (26)
 procedure SHIELD_CURSOR	( SHIELD_RECT :RECT; OFFSET_PT :POINT );					--| (27)
 function  GET_PICTURE	( PIC_ID :SHORT )						return PIC_HDL;	--| (28)

				-- MISCELLANEOUS UTILITIES

 function  DELTA_POINT	( PTA, PTB :POINT )						return LONG;	--| (29)
 function  SLOPE_FROM_ANGLE	( ANGLE :SHORT )						return FIXED;	--| (30)
 function  ANGLE_FROM_SLOPE	( SLOPE :FIXED )						return SHORT;	--| (31)


  TOOL_UTILS_TOC		:constant DISPATCH.TOC ( 0..31 ) := (						--| TABLE DE SAUT
		-- 0  A  7
		FIX_RATIO'ADDRESS,		FIX_MUL'ADDRESS,
		FIX_ROUND'ADDRESS,		NEW_STRING'ADDRESS,
		SET_STRING'ADDRESS,		GET_STRING'ADDRESS,
		GET_IND_STRING'ADDRESS,	MUNGER'ADDRESS,
		-- 8  A  15
		PACK_BITS'ADDRESS,		UNPACK_BITS'ADDRESS,
		BIT_TST'ADDRESS,		BIT_SET'ADDRESS,
		BIT_CLR'ADDRESS,		BIT_AND'ADDRESS,
		BIT_OR'ADDRESS,		BIT_XOR'ADDRESS,
		-- 16  A  23
		BIT_NOT'ADDRESS,		BIT_SHIFT'ADDRESS,
		HI_WORD'ADDRESS,		LO_WORD'ADDRESS,
		LONG_MUL'ADDRESS,		SCREEN_RES'ADDRESS,
		GET_ICON'ADDRESS,		PLOT_ICON'ADDRESS,
		-- 24  A  31
		GET_PATTERN'ADDRESS,	GET_IND_PATTERN'ADDRESS,
		GET_CURSOR'ADDRESS,		SHIELD_CURSOR'ADDRESS,
		GET_PICTURE'ADDRESS,	DELTA_POINT'ADDRESS,
		SLOPE_FROM_ANGLE'ADDRESS,	ANGLE_FROM_SLOPE'ADDRESS
		);
   
   --|##############################################################################################
   --|	FIXED POINT ARITHMETIC
   --|##############################################################################################
      --|///////////////////////////////////////////////////////////////////////////////////////////
      --|	FUNCTION FIX_RATIO
       function FIX_RATIO ( NUMER, DENOM :SHORT ) return FIXED is
         N	: SHORT	:= NUMER;
         D	: SHORT	:= DENOM;
         SIGNE	: SHORT	:= 1;
         F	: LONG;
      begin
         if N < 0 then N := -N; SIGNE := -SIGNE; end if;						--| SI LE NUMERATEUR EST NEGATIF, LE RENDRE POSITIF ET BASCULER LE SIGNE
         if D < 0 then D := -D; SIGNE := -SIGNE; end if;						--| SI LE DENOMINATEUR EST NEGATIF, LE RENDRE POSITIF ET BASCULER LE SIGNE
         if D = 0 then F := 16#7FFFFFFF#;						--| SI LE DENOMINATEUR EST 0, RENDRE LA VALEUR POSITIVE MAXIMALE
         else
            F := LONG( N / D ) * 65536  +  LONG( N mod D) * 65536 / LONG( D );					--| QUOTIENT EN PARTIE HAUTE, ET RESTE*65536 DIV D EN PARTIE BASSE
         end if;
         if SIGNE = -1 then F := -F; end if;						--| SI LE SIGNE EST -, OPPOSER LE FIXE
         return FIXED(F);
      end;
   --|----------------------------------------------------------------------------------------------
   --|	FUNCTION FIX_FRAC_MUL
       function FIX_FRAC_MUL ( A, B :FIXED; DECALVIRGULE :SHORT ) return FIXED is
         LA	: LONG	:= LONG(A);
         LB	: LONG	:= LONG(B);
         SIGNE : SHORT	:= 1;
         FA, FB, EA, EB, EE, FF, FE, FRACTION, ENTIERE, RESULTAT	:LONG;
      begin
         SIGNE:= 1;
         if LA < 0 then LA := -LA; SIGNE := -SIGNE; end if;						--| SI L'ARGUMENT A EST NEGATIF, LE RENDRE POSITIF ET BASCULER LE SIGNE
         if LB < 0 then LB := -LB; SIGNE := -SIGNE; end if;						--| SI L'ARGUMENT B EST NEGATIF, LE RENDRE POSITIF ET BASCULER LE SIGNE
         if LA = 16#10000# then RESULTAT := LB; 
            goto RENDRESULTAT; end if;
         if LB = 16#10000# then RESULTAT := LA; 
            goto RENDRESULTAT; end if;
         FA:= LA mod 65536; FB:= LB mod 65536; EA := LA / 65536; EB := LB / 65536;
         EE := EA * EB;
         FE := FA * EB + EA * FB;
         FF := FA * FB;
         FRACTION := FF / 65536  +  FE mod 65536;
         ENTIERE := FE / 65536 + EE;
         if ENTIERE / 32768 /= 0 then RESULTAT := 16#7FFFFFFF#; 
            goto RENDRESULTAT; end if;
         RESULTAT := ENTIERE * 65536 + FRACTION;
      <<RENDRESULTAT>>
         if SIGNE = -1 then RESULTAT := -RESULTAT; end if;						--| SI LE SIGNE EST -, OPPOSER LE FIXE
         return FIXED(RESULTAT);
      end;
   --|//////////////////////////////////////////////////////////////////////////////////////////////
   --|	FUNCTION FIX_MUL
       function FIX_MUL ( A, B :FIXED ) return FIXED is
      begin
         return FIX_FRAC_MUL ( A, B, 0 );
      end;
   --|----------------------------------------------------------------------------------------------
   --|	FUNCTION FIXFRACDIV
   --FUNCTION FIXFRACDIV ( N,D: REELFIXE; NBETAPES: Z32): REELFIXE;
   --  LABEL ETAPEDIVISION, RENDMINMAX, FIN;
   --  VAR SIGNE: Z16; R: REELFIXE;
   --BEGIN
   --  SIGNE:= 1;
   --  IF (N<0) THEN BEGIN N:= -N; SIGNE:= -SIGNE; END;						--| SI LE NUMERATEUR EST NEGATIF, LE RENDRE POSITIF ET BASCULER LE SIGNE
   --  IF (D<0) THEN BEGIN D:= -D; SIGNE:= -SIGNE; END;						--| SI LE DENOMINATEUR EST NEGATIF, LE RENDRE POSITIF ET BASCULER LE SIGNE
   --  IF (D=0) THEN GOTO RENDMINMAX;							--| SI L'ON DIVISE PAR 0 RENDRE LA VALEUR MAXIMALE SUIVANT LE SIGNE
   --  R:= 0;								--| RESULTAT INITIALISEA0
      --  IF (N=0) THEN GOTO FIN;							--| SI LE NUMERATEUR EST NUL RENDRE CE RESULTAT NUL
   --
   --  WHILE (D>0) DO BEGIN INC(NBETAPES); D:=BSL(Z32(D),1); END;					--| MONTER LE PREMIER BITA1 DU DENOMINATEUR EN POSITION 31 ET AUGMENTER LE NOMBRE D'ETAPES
   --  WHILE (N>0) DO BEGIN DEC(NBETAPES); N:=BSL(Z32(N),1); END;					--| MONTER LE PREMIER BITA1 DU NUMERATEUR EN POSITION 31 ET ABAISSER LE NOMBRE D'ETAPES
   --  D:= BSR(Z32(D),1); N:= BSR(Z32(N),1);						--| REMETTRE EN POSITIF
   --
   --  IF (NBETAPES<=0) THEN GOTO FIN;							--| LE NUMERATEUR EST TRES PETIT DEVANT LE DENOMINATEUR, RESULTAT 0
   --  IF (NBETAPES>=32) THEN GOTO RENDMINMAX;						--| LE DENOMINATEUR EST TRES PETIT DEVANT LE NUMERATEUR, RENDRE LA VALEUR MAXIMALE SUIVANT LE SIGNE
   --ETAPEDIVISION:
   --  IF (N32(D)<=N32(N)) THEN BEGIN N:= N-D; INC(R); END;						--| SI LE NUMERATEUR CONTIENT LE DENOMINATEUR, RETRANCHER LE DENOMINATEUR DU NUMERATEUR, AUGMENTER LE RESULTAT
   --  DEC(NBETAPES); IF (NBETAPES>0) THEN BEGIN						--| UNE ETAPE DE MOINS, S'IL EN RESTE RECOMMENCER
   --    R:= BSL(Z32(R),1); N:= BSL(Z32(N),1);						--| DECALER LE RESULTAT ET LE NUMERATEUR/RESTEAGAUCHE
   --    GOTO ETAPEDIVISION;							--| ETAPE SUIVANTE
   --  END;
   --  IF (BAND(Z32(R),1)=1) THEN BEGIN R:= BSR(Z32(R),1); INC(R); END;					--| LE RESULTAT DECALE UNE FOIS DE TROPAGAUCHE EST RAMENEADROITE
   --  IF (R<0) THEN GOTO RENDMINMAX;							--| LE RESULTAT EST NEGATIF, RENDRE LA VALEUR LIMITE SUIVANT LE SIGNE
   --  IF (SIGNE=-1) THEN R:= -R;							--| REDONNER AU RESULTAT SON SIGNE
   --  GOTO FIN;								--| TERMINER
   --RENDMINMAX:
   --  R:=1; R:= BROTR(Z32(R),1);							--| R:= $8000_0000 VALEUR LA PLUS NEGATIVE
   --  IF (SIGNE=1) THEN R:= R-1;							--| DONNE A R LA VALEUR LA PLUS POSITIVE ($7FFF_FFFF)
   --FIN: FIXFRACDIV:= R;							--| RENDRE LE RESULTAT
   --END;
   --|//////////////////////////////////////////////////////////////////////////////////////////////
   --|	FUNCTION _FIXDIV
   --FUNCTION _FIXDIV (A, B: REELFIXE): REELFIXE;
   --BEGIN _FIXDIV:= FIXFRACDIV( A,B, 17); END;
   --|//////////////////////////////////////////////////////////////////////////////////////////////
   --|	FUNCTION FIX_ROUND
       function FIX_ROUND ( X :FIXED ) return SHORT is
         LX	: LONG	:= LONG(X);
         SIGNE	: SHORT	:= 1;
         RESULTAT	: SHORT;
      begin
         if LX < 0 then LX := -LX; SIGNE := -SIGNE; end if;						--| SI LE L'ARGUMENT EST NEGATIF, LE RENDRE POSITIF ET BASCULER LE SIGNE
         RESULTAT := SHORT( (LX + 16#00007FFF#) / 65536 );						--| AJOUTER 0,499.. PUIS PREPARER LE MOT HAUT SIGNE ET RENDRE LE RESULTAT
         if SIGNE < 0 then RESULTAT := -RESULTAT; end if;
         return RESULTAT;
      end;
   --|///////////////////////////////////////////////////////////////////////////////////////////////////}
   
-- STRING MANIPULATION

--|#################################################################################################
--|		FUNCTION NEW_STRING
function NEW_STRING ( THE_STRING :STRING ) return STRING_HDL is
begin
  if THE_STRING'LENGTH = 0 then return null; end if;
  declare
    H	: STRING_HDL	:= STRS.NEW_HANDLE ( THE_STRING'LENGTH );  
  begin
    H.all.all.E := THE_STRING'LENGTH;
    H.all.all.T(1..THE_STRING'LENGTH ) := STRS.TABLE_ELEMENTS(THE_STRING);
    return H;
  end;
end NEW_STRING;
--|#################################################################################################
--|		PROCEDURE SET_STRING
procedure SET_STRING ( H :in out STRING_HDL; THE_STRING :STRING ) is
  A	: POSITIVE	:= THE_STRING'FIRST;
  B	: POSITIVE	:= THE_STRING'LAST;
  subtype OBJET	is STRS.OBJET ( A, B );
  use STRS;
begin
  if H = null then
    H:= STRS.NEW_HANDLE ( THE_STRING'LENGTH );
  else
    STRS.SET_HANDLE_SIZE ( H, THE_STRING'LENGTH );
  end if;
  H.all.all.E := THE_STRING'LENGTH;
  H.all.all.T( A..B ) := STRS.TABLE_ELEMENTS(THE_STRING);
end SET_STRING;
--|#################################################################################################
--|		FUNCTION GET_STRING
function GET_STRING ( STRING_ID :SHORT ) return STRING_HDL is
  function TO_STRING_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, STRING_HDL );
begin
  return TO_STRING_HDL ( KALINDA.RESOURCES.GET_RESOURCE ( ('S','T','R',' '), STRING_ID ) );
end GET_STRING;
--|#################################################################################################
--|		PROCEDURE GET_IND_STRING
procedure GET_IND_STRING ( STR_LIST_ID :SHORT; INDEX :SHORT; THE_STR :in out STR255 ) is
  function TO_STRING_HDL	is new UNCHECKED_CONVERSION ( MEMORY.HDL, STRING_HDL );
  H		: STRING_HDL		:= TO_STRING_HDL( KALINDA.RESOURCES.GET_RESOURCE ( ('S','T','R','#'), STR_LIST_ID ) );
  T		: STRS.TABLE_ELEMENTS	renames H.all.all.T;
  IC		: POSITIVE		:= 1;
  L		: NATURAL			:= CHAR'POS ( T(1) );
begin
  for N in 1..INDEX-1 loop
    IC := IC + L + 1;
    if IC > H.all.all.E then
      THE_STR.LEN := 0;
    end if;
    L := CHAR'POS ( T(IC) );
  end loop;
  THE_STR.LEN := UBYTE( L ); THE_STR.S ( 1.. L ) := STRING( T ( IC+1 .. IC+L ) );
end GET_IND_STRING;
--|#################################################################################################
       
-- BYTE MANIPULATION

--|#################################################################################################
--|		FUNCTION MUNGER
function MUNGER ( STR :STRING_HDL; START_POS :POSITIVE;
          	STR1 :STRING; S1 :POSITIVE; L1 :INTEGER;
	STR2 :STRING; S2 :POSITIVE; L2 :NATURAL ) return NATURAL is

  H	: STRING_HDL	:= STR;
  LH	: NATURAL	:= H.all.all.E;						--| LONGUEUR INITIALE DE STR
begin
--
--	CHAINE MODELE DE RECHERCHE VIDE
--	-------------------------------
  if STR1 = "" then								--| CHAINE MODELE DE RECHERCHE VIDE : STR1 REMPLACEMENTS/INSERTION DE STR2
--
--	REMPLACEMENT DE START_POS A LA FIN DE H PAR STR2 ( S2 .. S2+L2-1 )
--
    if L1 < 0 then								--| REMPLACEMENT DE START_POS A LA FIN DE H PAR STR2(S2..S2+L2-1)
      declare
        NEW_LH	: NATURAL	:= START_POS + L2 - 1;					--| NOUVELLE LONGUEUR      
      begin
        STRS.SET_HANDLE_SIZE ( H, NEW_LH );						--| METTRE STR A LA TAILLE FINALE
        STR.all.all.E := NEW_LH;							--| TAILLE EN ENTETE (SET_HANDLE_SIZE NE LE FAIT PAS : ENTETE LIMITED PRIVATE ! )
        declare
          S	: STRS.TABLE_ELEMENTS	renames H.all.all.T;				--| ACCES COMMODE A LA CHAINE
        begin
          S( START_POS..NEW_LH ) := STRS.TABLE_ELEMENTS( STR2( S2..S2+L2-1 ) );					--| PLACER STR2
          return NEW_LH + 1;							--| LIEU APRES LE REMPLACEMENT
        end;
      end;       
--
--	REMPLACEMENT DE [START_POS .. START_POS+L1-1] PAR STR2 ( S2 .. S2+L2-1 )
--         
    elsif L1 > 0 then							--| REMPLACEMENT DE START_POS..START_POS+L1-1 PAR STR2(S2..S2+L2-1)
      declare
        DELTA_L	: INTEGER	:= L2 - L1;
        NEW_LH	: NATURAL	:= LH + DELTA_L;						--| NOUVELLE LONGUEUR      
      begin
        if L2 > L1 then							--| LE RESULTAT EST PLUS LONG
          STRS.SET_HANDLE_SIZE ( H, NEW_LH );						--| ALLONGER LA CHAINE MAINTENANT !
          STR.all.all.E := NEW_LH;							--| TAILLE EN ENTETE (SET_HANDLE_SIZE NE LE FAIT PAS : ENTETE LIMITED PRIVATE ! )
        end if;
        declare
          S	: STRS.TABLE_ELEMENTS	renames H.all.all.T;
        begin
          S( START_POS+L2..NEW_LH ) := S( START_POS+L1..LH );					--| DECALER LA FIN DE STR APRES START_POS+L1-1
          S( START_POS..START_POS+L2-1 ) := STRS.TABLE_ELEMENTS( STR2( S2..S2+L2-1 ) );				--| PLACER STR2 DANS LE TROU
        end;
        if L2 < L1 then							--| LE RESULTAT EST MOINS LONG
          STRS.SET_HANDLE_SIZE ( H, NEW_LH );						--| RACCOURCIR LA CHAINE
          STR.all.all.E := NEW_LH;							--| TAILLE EN ENTETE (SET_HANDLE_SIZE NE LE FAIT PAS : ENTETE LIMITED PRIVATE ! )
        end if;
        return START_POS + L2;							--| LIEU APRES LE REMPLACEMENT
      end;
--
--	INSERTION DE STR2 ( S2 .. S2+L2-1 ) AU START_POS
--
    else								--| INSERTION DE STR2(S2..S2+L2-1) AU START_POS
      declare
        NEW_LH	: NATURAL	:= LH + L2;						--| NOUVELLE LONGUEUR      
      begin
        STRS.SET_HANDLE_SIZE ( H, NEW_LH );						--| ALLONGER LA CHAINE MAINTENANT !
        STR.all.all.E := NEW_LH;							--| TAILLE EN ENTETE (SET_HANDLE_SIZE NE LE FAIT PAS : ENTETE LIMITED PRIVATE ! )
        declare
          S	: STRS.TABLE_ELEMENTS	renames H.all.all.T;
        begin
          S( START_POS+L2..NEW_LH ) := S( START_POS..LH );						--| DECALER LA FIN DE STR APRES START_POS+L2-1
          S( START_POS..START_POS+L2-1 ) := STRS.TABLE_ELEMENTS( STR2( S2..S2+L2-1 ) );				--| PLACER STR2 DANS LE TROU
        end;
      end;
      return START_POS + L2;							--| LIEU APRES L INSERTION
    end if;
--
--	CHAINE MODELE DE RECHERCHE STR1 NON VIDE
--	----------------------------------------
  else
--
--	TENTER DE TROUVER STR1 AU DELA DU START_POS
--
    declare
      FOUND_POS	: POSITIVE;							--| POSITION DE DECOUVERTE
    begin

ESSAYE_TROUVER:
      declare
        S	: STRS.TABLE_ELEMENTS	renames H.all.all.T;				--| ACCES COMMODE
        I	: POSITIVE		:= START_POS;					--| INDICE DE PARCOURS STR
      begin
FIND_REMPLACEE:
        loop
          declare
            J	: POSITIVE	:= S1;						--| INDICE DE PARCOURS STR1 : SE REMETTRE AU DEBUT DE LA CHAINE MODELE
          begin
FIND_START:								--| AVANCER POUR TROUVER LE DEBUT POSSIBLE DE STR1
            loop
              if I > LH then return 0; end if;						--| ON DEPASSE LA FIN SANS AVOIR TROUVE : STR1 N EST PAS DANS STR RENDRE UNE VALEUR NON INDICE DE CHAINE
              exit when S(I) = STR1(J);							--| ON A UN DEBUT POSSIBLE EN I SORTIR
              I := I + 1;							--| SINON AVANCER
            end loop FIND_START;           
MATCH:								--| ON A TROUVE UN DEBUT POSSIBLE, VOIR SI CA CONTINUE !
            declare
              K	: POSITIVE	:= I;						--| LE LIEU DU DEBUT CORRESPONDANT SUR STR
              L	: NATURAL	:= L1;						--| NOMBRE DE CARACTERES A COMPARER
            begin
              loop
                L := L - 1;							--| DECREMENTER L ON A DEJA UN CARACTERE DE DEBIT CORRESPONDANT
                exit FIND_REMPLACEE when L = 0;						--| TOUTES LES COMPARAISONS ONT ETE FAITES AVEC SUCCES
                K := K + 1;							--| MONTER SUR STR
                J := J + 1;							--| MONTER SUR STR1
                exit when S(K) /= STR1(J);						--| DESACCORD SORTIR POUR RECHERCHER UN DEBUT
              end loop;
            end MATCH;
          end;
          I := I + 1;							--| MONTER LE POINT DE DEBUT DE COMPARAISON          
        end loop FIND_REMPLACEE;

        FOUND_POS := I;							--| I EST LA POSITION DE DECOUVERTE

      end ESSAYE_TROUVER;

<<TROUVE>>								--| STR1 A ETE TROUVEE DANS STR A LA POSITION I

--
--	SIMPLE RECHERCHE DE STR1 DANS STR
--
      if L2 < 0 then							--| SIMPLE RECHERCHE DE STR1(S1..S1+L1-1) AU DELA DU START_POS
        return FOUND_POS;							--| RENDRE LA POSITION DE DECOUVERTE
--
--	DESTRUCTION DANS STR DE LA SECTION IDENTIQUE A STR1
--
      elsif L2 = 0 then							--| DESTRUCTION DE STR1(S1..S1+L1-1) AU DELA DU START_POS
        declare
          NEW_LH	: NATURAL	:= LH - L1;						--| NOUVELLE LONGUEUR      
        begin
          declare
            S	: STRS.TABLE_ELEMENTS	renames H.all.all.T;
          begin
            S( FOUND_POS..NEW_LH ) := S( FOUND_POS+L1..LH );					--| RAMENER LA FIN SUR LA SECTION DETRUITE
          end; 
          STRS.SET_HANDLE_SIZE ( H, NEW_LH );						--| RACCOURCIR LA CHAINE
          STR.all.all.E := NEW_LH;							--| TAILLE EN ENTETE (SET_HANDLE_SIZE NE LE FAIT PAS : ENTETE LIMITED PRIVATE ! )
          return FOUND_POS;
        end;
--
--	REMPLACEMENT PAR STR2 DANS STR DE LA SECTION IDENTIQUE A STR1
--
      else								--| REMPLACEMENT DE STR1(S1..S1+L1-1) AU DELA DU START_POS PAR STR2(S2..S2+L2-1)
        declare
          DELTA_L	: INTEGER	:= L2 - L1;
          NEW_LH	: NATURAL	:= LH + DELTA_L;						--| NOUVELLE LONGUEUR      
        begin
          if L2 > L1 then
            STRS.SET_HANDLE_SIZE ( H, NEW_LH );						--| ALLONGER LA CHAINE MAINTENANT !
            STR.all.all.E := NEW_LH;							--| TAILLE EN ENTETE (SET_HANDLE_SIZE NE LE FAIT PAS : ENTETE LIMITED PRIVATE ! )
          end if;
                     
          declare
            S	: STRS.TABLE_ELEMENTS	renames H.all.all.T;
          begin
            S( FOUND_POS+L2..NEW_LH ) := S( FOUND_POS+L1..LH );					--| DECALER LE RESTE
            S( FOUND_POS..FOUND_POS+L2-1 ) := STRS.TABLE_ELEMENTS( STR2( S2..S2+L2-1 ) );				--| FAIRE LA SUBSTITUTION
          end; 
                  	 
          if L2 < L1 then
            STRS.SET_HANDLE_SIZE ( H, NEW_LH );						--| RACCOURCIR LA CHAINE
            STR.all.all.E := NEW_LH;							--| TAILLE EN ENTETE (SET_HANDLE_SIZE NE LE FAIT PAS : ENTETE LIMITED PRIVATE ! )
          end if;
        end;
        return FOUND_POS+L2;
      end if;
    end;
  end if;
end MUNGER;
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|					
procedure PACK_BITS ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT ) is
begin
  SRC_PTR := DST_PTR; DST_PTR := SRC_PTR;	--| A MODIFIER BIEN SUR (JUSTE LA POUR EVITER DES WARNINGS)
end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       procedure UNPACK_BITS ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT ) is
      begin null;
      end;
   --|	BIT MANIPULATION
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       function  BIT_TST ( BYTE_PTR :PTR; BIT_NUM :LONG ) return BOOLEAN is
      begin 
         return TRUE;
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       procedure BIT_SET ( BYTE_PTR :PTR; BIT_NUM :LONG ) is
      begin null;
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       procedure BIT_CLR ( BYTE_PTR :PTR; BIT_NUM :LONG ) is
      begin null;
      end;
      
      -- LOGICAL OPERATIONS
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       function BIT_AND ( VALUE1, VALUE2 :LONG ) return LONG is
      begin 
         return 0;
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       function BIT_OR ( VALUE1, VALUE2 :LONG ) return LONG is
      begin 
         return 0;
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       function BIT_XOR ( VALUE1, VALUE2 :LONG ) return LONG is
      begin 
         return 0;
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       function BIT_NOT ( VALUE :LONG ) return LONG is
      begin 
         return 0;
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       function BIT_SHIFT ( VALUE :LONG; COUNT :SHORT ) return LONG is
      begin 
         return 0;
      end;
   
      
      -- OTHER OPERATIONS ON LONG INTEGERS
       function HI_WORD ( X :LONG ) return SHORT is
      begin 
         return 0;
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       function LO_WORD ( X :LONG ) return SHORT is
      begin 
         return 0;
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       procedure LONG_MUL ( A, B :LONG; DEST :out INT_64_BIT ) is
      begin DEST := (0, 0);
      end;
      
      -- GRAPHIC UTILITIES
   
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       procedure SCREEN_RES ( SCRN_H_RES, SCRN_V_RES :out SHORT ) is
      begin
         SCRN_H_RES := 72; SCRN_V_RES := 72;
      end;
--|#################################################################################################
--|	FUNCTION  GET_ICON
function  GET_ICON ( ICON_ID :SHORT ) return ICON_HDL  is
begin
  return ICNS.TO_HDL( KALINDA.RESOURCES.GET_RESOURCE ( ('I','C','O','N'), ICON_ID ) );
end;
--|#################################################################################################
--|	PROCEDURE PLOT_ICON
procedure PLOT_ICON ( THE_RECT :RECT; THE_ICON :ICON_HDL ) is
begin
  DRAW.COPY_MASK(
            SRC_BITS	=> ( THE_ICON.all.all.O.D'ADDRESS,   4, ((0,0),(32,32)) ),
            MSK_BITS	=> ( THE_ICON.all.all.O.MSK'ADDRESS, 4, ((0,0),(32,32)) ),
            DST_BITS	=> GET_PORT.all.all.O.PORT_BITS,
            SRC_RECT	=> ((0,0),(32,32)),
            MSK_RECT	=> ((0,0),(32,32)),
            DST_RECT	=> THE_RECT
            );
end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       function GET_PATTERN ( PAT_ID :SHORT ) return PAT_HDL is
          function TO_PAT_HDL is new UNCHECKED_CONVERSION( MEMORY.HDL, PAT_HDL );
      begin
         return TO_PAT_HDL ( KALINDA.RESOURCES.GET_RESOURCE ( ('P','A','T',' '), PAT_ID ) );
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       procedure GET_IND_PATTERN ( THE_PATTERN :out PATTERN; PAT_LIST_ID :SHORT; INDEX :SHORT ) is
         H	: HDL;
         type APAT_LIST	is access PAT_LIST;
          function TO_APAT_LIST is new UNCHECKED_CONVERSION ( PTR, APAT_LIST );
      begin
         H := KALINDA.RESOURCES.GET_RESOURCE ( ('P','A','T','#'), PAT_LIST_ID );
         THE_PATTERN := TO_APAT_LIST ( H.all ).all.PATS(INDEX);
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       function  GET_CURSOR ( CURSOR_ID :SHORT ) return CURS_HDL is
          function TO_CURS_HDL is new UNCHECKED_CONVERSION ( MEMORY.HDL, CURS_HDL );
      begin
         return TO_CURS_HDL ( KALINDA.RESOURCES.GET_RESOURCE ( ('C','U','R','S'), CURSOR_ID ) );
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       procedure SHIELD_CURSOR ( SHIELD_RECT :RECT; OFFSET_PT :POINT ) is
      begin null;
      end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|					
       function GET_PICTURE ( PIC_ID :SHORT ) return PIC_HDL is
          function TO_PIC_HDL is new UNCHECKED_CONVERSION ( MEMORY.HDL, PIC_HDL );
      begin
         return TO_PIC_HDL ( KALINDA.RESOURCES.GET_RESOURCE ( ('P','I','C','T'), PIC_ID ) );
      end;
      
      -- MISCELLANEOUS UTILITIES
       function DELTA_POINT ( PTA, PTB :POINT ) return LONG is
      begin 
         return 0;
      end;
       function SLOPE_FROM_ANGLE ( ANGLE :SHORT ) return FIXED is
      begin 
         return 0;
      end;
       function ANGLE_FROM_SLOPE ( SLOPE :FIXED ) return SHORT is
      begin 
         return 0;
      end;

begin
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_TOOL_UTILS ) := TOOL_UTILS_TOC'ADDRESS;	--| PORTER L'ADRESSE DE TOC TOOL_UTILS DANS LA TABLE DES TOCS DU SYSTEME
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
end IMPL;



----|-------------------------------------------------------------------------------------------------}
--  TYPE RECFIXE	= RECORD E,F: Z16; END;
--
--
--
--
----|###################################################################################################}
----|	STRING MANIPULATION			
----|###################################################################################################}
----|///////////////////////////////////////////////////////////////////////////////////////////////////}
----|33)	PROCEDURE _GETINDSTRING		
--PROCEDURE _GETINDSTRING (VAR THESTRING: STRING; STRLISTID, INDEX: Z16);
--  LABEL FIN;
--  VAR STRL_HDL: HDL; AN: AZ16; ACH: ACHN; NCH: Z32;
--BEGIN
--  THESTRING[0]:= CHR(0);				--| CHA"NE VIDE RENDUE EN CAS D'ERREUR
--  IF (INDEX < 1) THEN GOTO FIN;				--| TERMINER TOUT DE SUITE SI L'INDEX EST HORS GAMME VERS LE BAS
--  _GETRESOURCE(RESTYPE(Z32('STRL')), STRLISTID, STRL_HDL);			--| ALLER CHERCHER LA LISTE DE CHA"NES
--  IF (STRL_HDL = NIL) THEN GOTO FIN;				--|ES'IL Y A EU UN PROBLEME, TERMINER
--  AN:= AZ16(STRL_HDL^);				--|EPOINTER LE NOMBRE DE CHA"NES
--  IF (INDEX > AN^) THEN GOTO FIN;				--|ETERMINER SI L'INDEX EST HORS GAMME VERS LE HAUT
--  ACH:= ACHN(ADR(STRL_HDL^) + SIZEOF(Z16));			--| POINTER LA PREMIERE CHA"NE
--  FOR NCH:=1 TO INDEX-1 DO ACH:= ACHN(ADR(ACH) + AU1(ACH)^ +1);		--| PASSER LES INDEX-1 CHA"NES AVANT CELLE DEMANDEE
--  _BLOCKMOVE(ADR(ACH), ADR(@THESTRING), AU1(ACH)^ +1);			--| RECOPIER LA CHA"NE DEMANDEE
--FIN: END;
----|///////////////////////////////////////////////////////////////////////////////////////////////////}
--
--
--
----|###################################################################################################}
----|	BYTE MANIPULATION			
----|###################################################################################################}
----|-------------------------------------------------------------------------------------------------}
----|	FUNCTION SEARCHSTRING
--FUNCTION SEARCHSTRING (H: HDL; TH: ENT; ADR1: ADR; LEN1: ENT): ENT;
--  LABEL STARTCOMPARE, COMPARE, FOUND, FOUNDEND;
--  VAR ASEARCH, AEND, AREF: ADR; INDEX: ENT;
--BEGIN SEARCHSTRING:= -1;				--| RIEN TROUVE
--  ASEARCH:= ADR(H^); AEND:= ASEARCH + TH;			--| ADRESSES DE DEBUT ET DE FIN DE LA RECHERCHE
--STARTCOMPARE:
--  AREF:= ADR1; INDEX:= 0;				--| POINTER LE DEBUT DE LA CHA"NE EXEMPLE, PAS DE CARACTERE CORRESPONDANT
--COMPARE:
--  IF ( ACAR(ASEARCH)^ = ACAR(AREF)^ ) THEN BEGIN			--| SI CARACTERES IDENTIQUES
--    INC(INDEX); INC(ASEARCH); IF (INDEX = LEN1) THEN GOTO FOUND;		--| NB DE CARACTERES CORRESPONDANTS ET ADRESSE DE RECHERCHE INCREMENTES, SI LEN1 ATTEINTE CHA"NE TROUVEE
--    IF (ASEARCH >= AEND) THEN GOTO FOUNDEND;			--| SI FIN DE RECHERCHE ATTEINTE, TERMINER SANS AVOIR TROUVE
--    INC(AREF); GOTO COMPARE;				--| PROGRESSER SUR LA CHA"NE EXEMPLE ET CONTINUER LA COMPARAISON
--  END
--  ELSE BEGIN INC(ASEARCH); IF (ASEARCH >= AEND) THEN GOTO FOUNDEND; GOTO STARTCOMPARE; END;	--| CARACTERES DIFFERENTS, PROGRESSER SUR LA CHA"NE DE RECHERCHE, TERMINER SI FIN ATTEINTE
--FOUND:
--  SEARCHSTRING:= ASEARCH - ADR(H^) - LEN1;			--| ON A TROUVE, RENDRE L'OFFSET DE LA CHA"NE TROUVEE
--FOUNDEND:
--END;
----|###################################################################################################}
----|	BIT MANIPULATION			
----|###################################################################################################}
----|///////////////////////////////////////////////////////////////////////////////////////////////////}
----|11)	FUNCTION _BITTST			
--FUNCTION _BITTST (BYTEPTR: ADR; BITNUM: Z32): BOOLEAN;
--BEGIN _BITTST:= BTST( AS1(BYTEPTR + BSR(BITNUM,3))^, BAND(BITNUM, 7) ); END;
----|///////////////////////////////////////////////////////////////////////////////////////////////////}
----|12)	PROCEDURE _BITSET			
--PROCEDURE _BITSET (BYTEPTR: ADR; BITNUM: Z32);
--BEGIN BSET( AS1(BYTEPTR + BSR(BITNUM,3))^, BAND(BITNUM, 7) ); END;
----|///////////////////////////////////////////////////////////////////////////////////////////////////}
----|13)	PROCEDURE _BITCLR			
--PROCEDURE _BITCLR (BYTEPTR: ADR; BITNUM: Z32);
--BEGIN BCLR( AS1(BYTEPTR + BSR(BITNUM,3))^, BAND(BITNUM, 7) ); END;
----|///////////////////////////////////////////////////////////////////////////////////////////////////}
--
--
--
----|###################################################################################################}
----|	OTHER OPERATIONS ON Z32		
----|###################################################################################################}
----|///////////////////////////////////////////////////////////////////////////////////////////////////}
----|33)	FUNCTION _HIWORD			
--FUNCTION _HIWORD (X: Z32): Z16; BEGIN _HIWORD:= BSR(BAND(X, $FFFF0000),16); END;
----|///////////////////////////////////////////////////////////////////////////////////////////////////}
----|33)	FUNCTION _LOWORD			
--FUNCTION _LOWORD (X: Z32): Z16; BEGIN _LOWORD:= BAND(X,$0000FFFF); END;
--
