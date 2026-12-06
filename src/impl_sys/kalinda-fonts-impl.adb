with UNCHECKED_CONVERSION;
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--|                                        KALINDA.FONTS.IMPL
separate( KALINDA.FONTS )
package body IMPL is
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  use SYSTEM, TYPES, DRAW;
 
-- GETTING FONT INFORMATION

  procedure GET_FONT_NAME	( FONT_NUM :SHORT; THE_NAME :out STRING );			--| (0)
  procedure GET_F_NUM	( FONT_NAME :STRING; THE_NUM :out SHORT );			--| (1)
  function  REAL_FONT	( FONT_NUM :SHORT; SIZE :SHORT )		return BOOLEAN;		--| (2)

--| KEEPING FONTS IN MEMORY

  procedure SET_FONT_LOCK	( LOCK_FLAG :BOOLEAN );				--| (3)

--| ADVANCED ROUTINE
  function  FM_SWAP_FONT	( IN_REC :FM_INPUT )		return FM_OUT_PTR;		--| (4)


  FONTS_TOC		:constant DISPATCH.TOC ( 0..4 ) := (				--| TABLE DE SAUT
		-- 0  A  4
		IMPL.GET_FONT_NAME'ADDRESS,	IMPL.GET_F_NUM'ADDRESS,
		IMPL.REAL_FONT'ADDRESS,	IMPL.SET_FONT_LOCK'ADDRESS,
		IMPL.FM_SWAP_FONT'ADDRESS
		);





  function TO_FM_OUT_PTR is new UNCHECKED_CONVERSION ( ADDRESS, FM_OUT_PTR );
   
  MAX_BUF_FNT		: constant := 16;			--| NOMBRE DE POLICE/TAILLE CACHES
  type FMO_IDX		is range 0..MAX_BUF_FNT;		--| SERT DE POINTEUR POUR LES ENTREES DE CACHE FM_OUTPUT
  subtype FMO_NB		is FMO_IDX range 1..FMO_IDX'LAST;		--| N° D'UNE ENTREE EXISTANTE
   
  type FM_BUFF_REC		is record			--| PAGE DE CACHE
		NEXT	: FMO_IDX;		--| LA SUIVANTE PLUS ANCIENNE (OU UNE LIBRE SI DANS LISTE DES LIBRES)
		FAMILY	: SHORT;		--| N° DE POLICE SERT A L'INDEXATION
		SIZE	: SHORT;		--| TAILLE DE POLICE, MEME USAGE
		BLK	: FM_OUTPUT;		--| LE BLOC FM_OUTPUT
		end record;
   
  type FM_OUT_BUFF		is array (FMO_NB) of FM_BUFF_REC;		--| TYPE POUR LE TAMPON DE CACHE
   
  FMO		: FM_OUT_BUFF;			--| LE CACHE LUI MEME
  FREE_FMO		: FMO_IDX;			--| L'INDICE D'UNE PAGE LIBRE (OU 0 S'IL N'Y EN A PLUS)
  FIRST_FMO		: FMO_IDX;			--| L'INDICE DE LA PAGE LA PLUS RECEMMENT UTILISEE
         
--|#################################################################################################
--|	PROCEDURE GET_FONT_NAME
procedure GET_FONT_NAME ( FONT_NUM :SHORT; THE_NAME :out STRING ) is
begin
  case FONT_NUM is
  when 0 => THE_NAME := "SYSTEM_FONT";
  when 1 => THE_NAME := "APPL_FONT";
  when 2 => THE_NAME := "NEWYORK";
  when 3 => THE_NAME := "GENEVA";
  when 4 => THE_NAME := "MONACO";
  when 5 => THE_NAME := "TIMES";
  when 6 => THE_NAME := "COURIER";
  when others => THE_NAME := "";
  end case;
end;
--|#################################################################################################
--|	PROCEDURE GET_F_NUM
procedure GET_F_NUM ( FONT_NAME :STRING; THE_NUM :out SHORT ) is
begin
  if FONT_NAME = "SYSTEM_FONT" then THE_NUM := 0;
  elsif FONT_NAME = "APPL_FONT" then THE_NUM := 1;
  elsif FONT_NAME = "NEWYORK" then THE_NUM := 2;
  elsif FONT_NAME = "GENEVA" then THE_NUM := 3;
  elsif FONT_NAME = "MONACO" then THE_NUM := 4;
  elsif FONT_NAME = "TIMES" then THE_NUM := 5;
  elsif FONT_NAME = "COURIER" then THE_NUM := 6;
  else THE_NUM := -1;
  end if;
end;
--|#################################################################################################
--|	FUNCTION REAL_FONT
function REAL_FONT ( FONT_NUM :SHORT; SIZE :SHORT ) return BOOLEAN is
begin
  return TRUE;
end;
      
--| KEEPING FONTS IN MEMORY
      
--|#################################################################################################
--|	PROCEDURE SET_FONT_LOCK
procedure SET_FONT_LOCK ( LOCK_FLAG :BOOLEAN ) is
begin null;
end;
      
      
--| ADVANCED ROUTINE
      
--|#################################################################################################
--|	PROCEDURE FM_SWAP_FONT
function FM_SWAP_FONT ( IN_REC :FM_INPUT ) return FM_OUT_PTR is						--| LOT 6F : RECRITE. LE CACHE GARDE LA POLICE TROUVEE POUR UNE
  I			  : FMO_IDX		  := FIRST_FMO;					--| FAMILLE ET UNE TAILLE ; LE STYLE EST CALCULE A CHAQUE APPEL (IL
  P			  : FMO_IDX		  := 0;						--| RESTAIT CELUI DU PREMIER APPEL, ET BOLD N'AVAIT PAS DE VALEUR
  GRAS, OMBRE, LARGEUR, PENTE	  : SBYTE			  := 0;						--| HORS DU GRAS). LA POLICE ABSENTE EST REMPLACEE (ELLE LEVAIT
												--| CONSTRAINT_ERROR), ET LE CACHE PLEIN RECYCLE SA PLUS ANCIENNE
  function  TROUVE ( FAMILLE, TAILLE :SHORT ) return FONT_HDL is						--| PAGE (L'INDICE RESTAIT A 0 : CONSTRAINT_ERROR). LA POLICE :
    function TO_FONT_HDL	  is new UNCHECKED_CONVERSION ( MEMORY.HDL, FONT_HDL );				--| LA TAILLE 0 EST CELLE DU SYSTEME (12), APPL_FONT EST GENEVA
    FA			  : SHORT			  := FAMILLE;					--| (MACINTOSH PLUS) ; SINON LA TAILLE LA PLUS PROCHE DE LA
    TA			  : SHORT			  := TAILLE;					--| FAMILLE (SANS MISE A L'ECHELLE), SINON LE CHICAGO 12
    H			  : MEMORY.HDL;
    function  ESSAI ( F, S :SHORT ) return MEMORY.HDL is
    begin
      if F < 0 or F > 255 or S < 1 or S > 127 then return null; end if;
      return RESOURCES.GET_RESOURCE( ( 'F', 'O', 'N', 'T' ), F * 128 + S );
    end ESSAI;
  begin
    if TA <= 0 then TA := 12; end if;
    if FA = 1 then FA := 3; end if;
    H := ESSAI( FA, TA );
    for D in SHORT range 1 .. 126 loop
      exit when MEMORY."/="( H, null );
      H := ESSAI( FA, TA - D );
      if MEMORY."="( H, null ) then H := ESSAI( FA, TA + D ); end if;
    end loop;
    if MEMORY."="( H, null ) then H := ESSAI( 0, 12 ); end if;
    return TO_FONT_HDL( H );
  end TROUVE;

begin
  while I /= 0 and then ( FMO( I ).FAMILY /= IN_REC.FAMILY or FMO( I ).SIZE /= IN_REC.SIZE ) loop
    P := I;
    I := FMO( I ).NEXT;
  end loop;
  if I = 0 then											--| PAS DANS LE CACHE : UNE PAGE LIBRE, OU LA PLUS ANCIENNE
    if FREE_FMO /= 0 then
      I := FREE_FMO;
      FREE_FMO := FMO( I ).NEXT;
    else
      I := FIRST_FMO; P := 0;
      while FMO( I ).NEXT /= 0 loop P := I; I := FMO( I ).NEXT; end loop;
      FMO( P ).NEXT := 0;
    end if;
    FMO( I ).NEXT := FIRST_FMO;
    FIRST_FMO := I;
    FMO( I ).FAMILY := IN_REC.FAMILY;
    FMO( I ).SIZE := IN_REC.SIZE;
    FMO( I ).BLK.FNT_HDL := TROUVE( IN_REC.FAMILY, IN_REC.SIZE );
  elsif P /= 0 then											--| DANS LE CACHE : EN TETE (LA PLUS RECEMMENT UTILISEE)
    FMO( P ).NEXT := FMO( I ).NEXT;
    FMO( I ).NEXT := FIRST_FMO;
    FIRST_FMO := I;
  end if;
  if IN_REC.FACE( BOLD ) then GRAS := 1; end if;								--| LE STYLE : GRAS 1, ITALIQUE 1, CONTOUR 1, OMBRE 2, ETENDU +1,
  if IN_REC.FACE( ITALIC ) then PENTE := 1; end if;							--| CONDENSE -1 ; EXTRA EN EST LA SOMME (L'AVANCE DE CHAQUE
  if IN_REC.FACE( SHADOW ) then OMBRE := 2; elsif IN_REC.FACE( OUTLINE ) then OMBRE := 1; end if;			--| CARACTERE)
  if IN_REC.FACE( EXTEND ) then LARGEUR := LARGEUR + 1; end if;
  if IN_REC.FACE( CONDENSE ) then LARGEUR := LARGEUR - 1; end if;
  declare
    FR			  : FONT_REC		  renames FMO( I ).BLK.FNT_HDL.all.all;
  begin
    FMO( I ).BLK := ( FNT_HDL	  => FMO( I ).BLK.FNT_HDL,
                      BOLD	  => GRAS,
                      ITALIC	  => PENTE,
                      UL_OFFSET => 1,
                      UL_SHADOW => 1,
                      UL_THICK  => 1,
                      SHADOW	  => OMBRE,
                      EXTRA	  => GRAS + OMBRE + LARGEUR,
                      ASCENT	  => SBYTE( FR.ASCENT ),
                      DESCENT	  => SBYTE( FR.DESCENT ),
                      WID_MAX	  => SBYTE( FR.WID_MAX ) + GRAS + OMBRE + LARGEUR,
                      LEADING	  => SBYTE( FR.LEADING ),
                      UNUSED	  => 0,
                      NUMER	  => IN_REC.NUMER,
                      DENOM	  => IN_REC.DENOM );
  end;
  return TO_FM_OUT_PTR( FMO( I ).BLK'ADDRESS );
end FM_SWAP_FONT;
--|#################################################################################################
   
begin
  for I in FMO'FIRST..FMO'LAST loop
    FMO( I ).NEXT := I-1;
  end loop;
  FREE_FMO := FMO'LAST;

  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_FONTS ) := FONTS_TOC'ADDRESS;		--| PORTER L'ADRESSE DE TOC FONTS DANS LA TABLE DES TOCS DU SYSTEME

--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
end IMPL;
