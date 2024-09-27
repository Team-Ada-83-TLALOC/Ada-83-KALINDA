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
function FM_SWAP_FONT ( IN_REC :FM_INPUT ) return FM_OUT_PTR is
       
  function TO_FM_OUTPUT is new UNCHECKED_CONVERSION ( ADDRESS, FM_OUT_PTR );
          
  I	: FMO_IDX	:= FIRST_FMO;
  P	: FMO_IDX	:= 0;
begin
      
  while I /= 0 and then ( FMO(I).FAMILY /= IN_REC.FAMILY or FMO(I).SIZE /= IN_REC.SIZE ) loop
    P := I;
    I := FMO(I).NEXT;
  end loop;

  if I = 0 then					--| PAS TROUVE DANS LE CACHE
    if FREE_FMO /= 0 then				--| IL Y A UNE PAGE LIBRE
      I := FREE_FMO;				--| LA PRENDRE
      FREE_FMO := FMO(FREE_FMO).NEXT;				--| RECULER LE DEBUT DES LIBRES
    else					--| PAS DE LIBRE
      declare
        I		: FMO_IDX	:= FIRST_FMO;		--| INDICE DE PARCOURS
        P		: FMO_IDX	:= 0;		--| L'INDICE DE PAGE PRECEDENTE
      begin
        while FMO(I).NEXT /= 0 loop				--| ALLER JUSQU'EN FIN DE LISTE
          P := I;					--| CONSERVER LE PRECEDENT
          I := FMO(I).NEXT;				--| AVANCER L'INDICE D'EXPLORATION
        end loop;
        FMO(P).NEXT := 0;				--| FINIR LA LISTE AU PRECEDENT
      end;
    end if;
            
            --| ON A ICI L'INDICE D'UNE PAGE QUI ETAIT LIBRE OU DE LA PLUS ANCIENNE
    FMO(I).NEXT := FIRST_FMO;
    FIRST_FMO := I;
    FMO(I).FAMILY := IN_REC.FAMILY;
    FMO(I).SIZE := IN_REC.SIZE;
            
    declare
      FH	: FONT_HDL;				--| LA POIGNEE DE POLICE (OU NULL SI PAS NEED_BITS)
      ASCENT	: SBYTE;				--| LES PARAMETRES A EXTRAIRE DE LA RESSOURCE FONT OU FWID
      DESCENT	: SBYTE;
      WID_MAX	: SBYTE;
      LEADING	: SBYTE;
      BOLD_VAL	: SBYTE;
    begin
            
               --IF IN_REC.NEED_BITS THEN			--| ON VEUT LES IMAGES DES CARACTERES
      declare
        function TO_FONT_HDL is new UNCHECKED_CONVERSION ( MEMORY.HDL, FONT_HDL );
      begin
        FH := TO_FONT_HDL (  RESOURCES.GET_RESOURCE ( ('F','O','N','T'),		--| ALLER CHERCHER LA RESSOURCE FONT
                        	IN_REC.FAMILY * 128 + IN_REC.SIZE )
                        );
        declare
          FR	: FONT_REC	renames FH.all.all;			--| ACCES AU FONT_REC
        begin
          ASCENT := SBYTE(FR.ASCENT);				--| AMENER LES PARAMETRES
          DESCENT := SBYTE(FR.DESCENT);
          WID_MAX := SBYTE(FR.WID_MAX);
          LEADING := SBYTE(FR.LEADING);
        end;
      end;
               -- ELSE					--| ON NE VEUT PAS DES IMAGES DE CARACTERES
                  -- DECLARE
                      -- FUNCTION TO_FWID_HDL IS NEW UNCHECKED_CONVERSION ( MEMORY_HDL, FWID_HDL );
                     -- FWH: FWID_HDL := TO_FWID_HDL ( RESOURCES.GET_RESOURCE ( ('F','W','I','D'),,	--| ALLER CHERCHER LA RESSOURCE FWID
                  --    		IN_REC.FAMILY * 128 + IN_REC.SIZE )
                  -- 		);	
                     -- FW	: FWID_REC	RENAMES FWH.ALL.ALL;	--| ACCES AU FWID_REC
                  -- BEGIN
                     -- ASCENT := BYTE(FW.ASCENT);			--| AMENER LES PARAMETRES
                     -- DESCENT := BYTE(FW.DESCENT);
                     -- WID_MAX := BYTE(FW.WID_MAX);
                     -- LEADING := BYTE(FW.LEADING);
                     -- FH := NULL;
                  -- END;
               --END IF;
            
      if IN_REC.FACE(BOLD) then	--| A COMPLETER
        BOLD_VAL := 1;
      end if;
            
      FMO(I).BLK := (	
	FNT_HDL	=> FH,
	BOLD	=> BOLD_VAL,
	ITALIC	=> 0,
	UL_OFFSET	=> 0,
	UL_SHADOW	=> 0,
	UL_THICK	=> 0,
	SHADOW	=> 0,
	EXTRA	=> 0,
	ASCENT	=> ASCENT,
	DESCENT	=> DESCENT,
	WID_MAX	=> WID_MAX,
	LEADING	=> LEADING,
	UNUSED	=> 0,
	NUMER	=> IN_REC.NUMER,
	DENOM	=> IN_REC.DENOM
	);
    end;           
  else
    if P /= 0 then					--| TROUVE DANS LE CACHE, METTRE EN TETE DE LISTE (PLUS RECEMMENT UTILISE)
      FMO(P).NEXT := FMO(I).NEXT;
      FMO(I).NEXT := FIRST_FMO;
      FIRST_FMO := I;
    end if;
  end if;
         
  return TO_FM_OUT_PTR ( FMO(I).BLK'ADDRESS );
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
