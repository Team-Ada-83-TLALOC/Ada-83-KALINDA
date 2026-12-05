--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789|
--        1         2         3         4         5         6         7         8         9         0	|
-- COPYRIGHT 2023	|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3  HTTP://WWW.GNU.ORG/LICENCES/	|

with UNCHECKED_CONVERSION, DISPATCH;
--============================================================================================================

	package body 		MEMORY		is

--============================================================================================================

  subtype MEMORY_TOC		is DISPATCH.TOC ( 0..29 );						--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE MEMORY

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE MEMORY.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

--|___________________________________________________________________________________________________________
--|											(0

	procedure			NEW_ZONE		( HEAP_SIZE :SBYTES; STACK_SIZE :SBYTES := 0;
						  MASTERS :LONG := 0;
						  P_GROW_ZONE :ADDRESS := NULL_ADDRESS ) is
--|___________________________________________________________________________________________________________

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );				--| TABLE DE SAUT DECLAREE PAR MODELE PLACE EN ADRESSE DISPATCH( NUM )

  procedure JMP_NEW_ZONE ( HEAP_SIZE :SBYTES; STACK_SIZE :SBYTES := 0; MASTERS :LONG := 0;		--| SPECIF DU CORPS ROUTINE SYSTEME AUQUEL ON SAUTE
	        P_GROW_ZONE :ADDRESS := NULL_ADDRESS );
  pragma INTERFACE ( ADA, JMP_NEW_ZONE ); for JMP_NEW_ZONE use at JMP_TBL( 0 );				--| ELABORER SON ADRESSE EN INDEXANT DANS LA TABLE DE SAUT

begin JMP_NEW_ZONE( HEAP_SIZE, STACK_SIZE, MASTERS, P_GROW_ZONE );					--| SAUTER A LA ROUTINE A L ADRESSE DETERMINEE
end NEW_ZONE;
pragma INLINE( NEW_ZONE );									--| METTRE EN LIGNE L APPEL EXTERIEUR
--|___________________________________________________________________________________________________________
--|											(1)
	procedure			MORE_MASTERS		is

--|___________________________________________________________________________________________________________

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_MORE_MASTERS;
  pragma INTERFACE ( ADA, JMP_MORE_MASTERS ); for JMP_MORE_MASTERS use at JMP_TBL( 1 );

begin JMP_MORE_MASTERS; end MORE_MASTERS;
pragma INLINE( MORE_MASTERS );
--|___________________________________________________________________________________________________________

--|				GET_ZONE			(2)

--|___________________________________________________________________________________________________________
function GET_ZONE return ZONE is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_GET_ZONE return ZONE;
  pragma INTERFACE ( ADA, JMP_GET_ZONE ); for JMP_GET_ZONE use at JMP_TBL( 2 );

begin return JMP_GET_ZONE; end GET_ZONE;
pragma INLINE( GET_ZONE );
--|___________________________________________________________________________________________________________

--|				SET_ZONE			(3)

--|___________________________________________________________________________________________________________
procedure SET_ZONE ( Z :ZONE ) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_SET_ZONE ( Z :ZONE );
  pragma INTERFACE ( ADA, JMP_SET_ZONE ); for JMP_SET_ZONE use at JMP_TBL( 3 );

begin JMP_SET_ZONE ( Z ); end SET_ZONE;
pragma INLINE( SET_ZONE );
--|___________________________________________________________________________________________________________

--|				SYSTEM_ZONE		(4)

--|___________________________________________________________________________________________________________
function SYSTEM_ZONE return ZONE is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_SYSTEM_ZONE return ZONE;
  pragma INTERFACE ( ADA, JMP_SYSTEM_ZONE ); for JMP_SYSTEM_ZONE use at JMP_TBL( 4 );

begin
  return JMP_SYSTEM_ZONE;
end SYSTEM_ZONE;
pragma INLINE( SYSTEM_ZONE );
--|___________________________________________________________________________________________________________

--|				ORIG_ZONE			(5)

--|___________________________________________________________________________________________________________
function ORIG_ZONE return ZONE is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_ORIG_ZONE return ZONE;
  pragma INTERFACE ( ADA, JMP_ORIG_ZONE ); for JMP_ORIG_ZONE use at JMP_TBL( 5 );

begin
  return JMP_ORIG_ZONE;
end ORIG_ZONE;
pragma INLINE( ORIG_ZONE );
--|___________________________________________________________________________________________________________

--|				NEW_EMPTY_HANDLE		(6)

--|___________________________________________________________________________________________________________
function NEW_EMPTY_HANDLE return HDL is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_NEW_EMPTY_HANDLE return HDL;
  pragma INTERFACE ( ADA, JMP_NEW_EMPTY_HANDLE ); for JMP_NEW_EMPTY_HANDLE use at JMP_TBL( 6 );

begin
  return JMP_NEW_EMPTY_HANDLE;
end NEW_EMPTY_HANDLE;
pragma INLINE( NEW_EMPTY_HANDLE );
--|___________________________________________________________________________________________________________

--|				NEW_HANDLE		(7)

--|___________________________________________________________________________________________________________
function NEW_HANDLE ( NB_BITS :LONG ) return HDL is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_NEW_HANDLE ( NB_BITS :LONG ) return HDL;
  pragma INTERFACE ( ADA, JMP_NEW_HANDLE ); for JMP_NEW_HANDLE use at JMP_TBL( 7 );

begin return JMP_NEW_HANDLE ( NB_BITS ); end NEW_HANDLE;
pragma INLINE( NEW_HANDLE );
--|___________________________________________________________________________________________________________

--|				DISPOS_HANDLE		(8)

--|___________________________________________________________________________________________________________
procedure DISPOS_HANDLE ( H :in out HDL) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_DISPOS_HANDLE ( H :in out HDL);
  pragma INTERFACE ( ADA, JMP_DISPOS_HANDLE ); for JMP_DISPOS_HANDLE use at JMP_TBL( 8 );

begin JMP_DISPOS_HANDLE ( H ); end DISPOS_HANDLE;
pragma INLINE( DISPOS_HANDLE );
--|___________________________________________________________________________________________________________

--|				GET_HANDLE_SIZE		(9)

--|___________________________________________________________________________________________________________
function GET_HANDLE_SIZE ( H :HDL ) return SBYTES is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_GET_HANDLE_SIZE ( H :HDL ) return SBYTES;
  pragma INTERFACE ( ADA, JMP_GET_HANDLE_SIZE ); for JMP_GET_HANDLE_SIZE use at JMP_TBL( 9 );

begin return JMP_GET_HANDLE_SIZE ( H ); end GET_HANDLE_SIZE;
pragma INLINE( GET_HANDLE_SIZE );
--|___________________________________________________________________________________________________________

--|				SET_HANDLE_SIZE		(10)

--|___________________________________________________________________________________________________________
procedure SET_HANDLE_SIZE ( H :HDL; NB_BITS :LONG ) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_SET_HANDLE_SIZE ( H :HDL; NB_BITS :LONG );
  pragma INTERFACE ( ADA, JMP_SET_HANDLE_SIZE ); for JMP_SET_HANDLE_SIZE use at JMP_TBL( 10 );

begin JMP_SET_HANDLE_SIZE ( H, NB_BITS); end SET_HANDLE_SIZE;
pragma INLINE( SET_HANDLE_SIZE );
--|___________________________________________________________________________________________________________

--|				HANDLE_ZONE		(11)

--|___________________________________________________________________________________________________________
function HANDLE_ZONE ( H :HDL ) return ZONE is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_HANDLE_ZONE ( H :HDL ) return ZONE;
  pragma INTERFACE ( ADA, JMP_HANDLE_ZONE ); for JMP_HANDLE_ZONE use at JMP_TBL( 11 );

begin return JMP_HANDLE_ZONE ( H ); end HANDLE_ZONE;
pragma INLINE( HANDLE_ZONE );
--|___________________________________________________________________________________________________________

--|				RECOVER_HANDLE		(12)

--|___________________________________________________________________________________________________________
function RECOVER_HANDLE ( P :PTR ) return HDL is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_RECOVER_HANDLE ( P :PTR ) return HDL;
  pragma INTERFACE ( ADA, JMP_RECOVER_HANDLE ); for JMP_RECOVER_HANDLE use at JMP_TBL( 12 );

begin return JMP_RECOVER_HANDLE ( P ); end RECOVER_HANDLE;
pragma INLINE( RECOVER_HANDLE );
--|___________________________________________________________________________________________________________

--|				REALLOC_HANDLE		(13)

--|___________________________________________________________________________________________________________
procedure REALLOC_HANDLE ( H :HDL; NB_BITS :LONG ) is

   JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_REALLOC_HANDLE ( H :HDL; NB_BITS :LONG );
  pragma INTERFACE ( ADA, JMP_REALLOC_HANDLE ); for JMP_REALLOC_HANDLE use at JMP_TBL( 13 );

begin JMP_REALLOC_HANDLE ( H, NB_BITS ); end REALLOC_HANDLE;
pragma INLINE( REALLOC_HANDLE );
--|___________________________________________________________________________________________________________

--|				NEW_PTR			(14)

--|___________________________________________________________________________________________________________
function NEW_PTR ( NB_BITS :LONG; Z :ZONE:= GET_ZONE ) return PTR is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_NEW_PTR ( NB_BITS :LONG; Z :ZONE:= GET_ZONE ) return PTR;
  pragma INTERFACE ( ADA, JMP_NEW_PTR ); for JMP_NEW_PTR use at JMP_TBL( 14 );

begin return JMP_NEW_PTR ( NB_BITS, Z ); end NEW_PTR;
pragma INLINE( NEW_PTR );
--|___________________________________________________________________________________________________________

--|				DISPOS_PTR		(15)

--|___________________________________________________________________________________________________________
procedure DISPOS_PTR ( P :PTR ) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_DISPOS_PTR ( P :PTR );
  pragma INTERFACE ( ADA, JMP_DISPOS_PTR ); for JMP_DISPOS_PTR use at JMP_TBL( 15 );

begin JMP_DISPOS_PTR ( P ); end DISPOS_PTR;
pragma INLINE( DISPOS_PTR );
--|___________________________________________________________________________________________________________

--|				GET_PTR_SIZE		(16)

--|___________________________________________________________________________________________________________
function GET_PTR_SIZE ( P :PTR ) return LONG is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_GET_PTR_SIZE ( P :PTR ) return LONG;
  pragma INTERFACE ( ADA, JMP_GET_PTR_SIZE ); for JMP_GET_PTR_SIZE use at JMP_TBL( 16 );

begin return JMP_GET_PTR_SIZE ( P ); end GET_PTR_SIZE;
pragma INLINE( GET_PTR_SIZE );
--|___________________________________________________________________________________________________________

--|				SET_PTR_SIZE		(17)

--|___________________________________________________________________________________________________________
procedure SET_PTR_SIZE ( P :PTR; NB_BITS :LONG ) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_SET_PTR_SIZE ( P :PTR; NB_BITS :LONG );
  pragma INTERFACE ( ADA, JMP_SET_PTR_SIZE ); for JMP_SET_PTR_SIZE use at JMP_TBL( 17 );

begin JMP_SET_PTR_SIZE ( P, NB_BITS ); end SET_PTR_SIZE;
pragma INLINE( SET_PTR_SIZE );
--|___________________________________________________________________________________________________________

--|				PTR_ZONE			(18)

--|___________________________________________________________________________________________________________
function PTR_ZONE ( P :PTR ) return ZONE is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_PTR_ZONE ( P :PTR ) return ZONE;
  pragma INTERFACE ( ADA, JMP_PTR_ZONE ); for JMP_PTR_ZONE use at JMP_TBL( 18 );

begin return JMP_PTR_ZONE ( P ); end PTR_ZONE;
pragma INLINE( PTR_ZONE );
--|___________________________________________________________________________________________________________

--|				FREE_MEM			(19)

--|___________________________________________________________________________________________________________
function FREE_MEM ( Z :ZONE:= GET_ZONE ) return SBYTES is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_FREE_MEM ( Z :ZONE:= GET_ZONE ) return SBYTES;
  pragma INTERFACE ( ADA, JMP_FREE_MEM ); for JMP_FREE_MEM use at JMP_TBL( 19 );

begin return JMP_FREE_MEM ( Z ); end FREE_MEM;
pragma INLINE( FREE_MEM );
--|___________________________________________________________________________________________________________

--|				MAX_BLOCK			(20)

--|___________________________________________________________________________________________________________
function MAX_BLOCK ( Z :ZONE:= GET_ZONE ) return LONG is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_MAX_BLOCK ( Z :ZONE:= GET_ZONE ) return LONG;
  pragma INTERFACE ( ADA, JMP_MAX_BLOCK ); for JMP_MAX_BLOCK use at JMP_TBL( 20 );

begin return JMP_MAX_BLOCK ( Z ); end MAX_BLOCK;
pragma INLINE( MAX_BLOCK );
--|___________________________________________________________________________________________________________

--|				MAX_MEM			(21)

--|___________________________________________________________________________________________________________
procedure MAX_MEM ( NB_BITS :out LONG; Z :ZONE:= GET_ZONE ) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_MAX_MEM ( NB_BITS :out LONG; Z :ZONE:= GET_ZONE );
  pragma INTERFACE ( ADA, JMP_MAX_MEM ); for JMP_MAX_MEM use at JMP_TBL( 21 );

begin JMP_MAX_MEM ( NB_BITS, Z ); end MAX_MEM;
pragma INLINE( MAX_MEM );
--|___________________________________________________________________________________________________________

--|				COMPACT_MEM		(22)

--|___________________________________________________________________________________________________________
function COMPACT_MEM ( NB_BITS :LONG; Z :ZONE:= GET_ZONE ) return LONG is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_COMPACT_MEM ( NB_BITS :LONG; Z :ZONE:= GET_ZONE ) return LONG;
  pragma INTERFACE ( ADA, JMP_COMPACT_MEM ); for JMP_COMPACT_MEM use at JMP_TBL( 22 );

begin return JMP_COMPACT_MEM ( NB_BITS, Z ); end COMPACT_MEM;
pragma INLINE( COMPACT_MEM );
--|___________________________________________________________________________________________________________

--|				RESRV_MEM			(23)

--|___________________________________________________________________________________________________________
procedure RESRV_MEM ( NB_BITS :LONG; Z :ZONE:= GET_ZONE ) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_RESRV_MEM ( NB_BITS :LONG; Z :ZONE:= GET_ZONE );
  pragma INTERFACE ( ADA, JMP_RESRV_MEM ); for JMP_RESRV_MEM use at JMP_TBL( 23 );

begin JMP_RESRV_MEM ( NB_BITS, Z ); end RESRV_MEM;
pragma INLINE( RESRV_MEM );
--|___________________________________________________________________________________________________________

--|				PURGE_SPACE		(24)

--|___________________________________________________________________________________________________________
procedure PURGE_SPACE ( TOTAL, CONTIG :out LONG; Z :ZONE:= GET_ZONE ) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_PURGE_SPACE ( TOTAL, CONTIG :out LONG; Z :ZONE:= GET_ZONE );
  pragma INTERFACE ( ADA, JMP_PURGE_SPACE ); for JMP_PURGE_SPACE use at JMP_TBL( 24 );

begin JMP_PURGE_SPACE ( TOTAL, CONTIG, Z ); end PURGE_SPACE;
pragma INLINE( PURGE_SPACE );
--|___________________________________________________________________________________________________________

--|				PURGE_MEM			(25)

--|___________________________________________________________________________________________________________
procedure PURGE_MEM ( NB_BITS :LONG; Z :ZONE:= GET_ZONE ) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_PURGE_MEM ( NB_BITS :LONG; Z :ZONE:= GET_ZONE );
  pragma INTERFACE ( ADA, JMP_PURGE_MEM ); for JMP_PURGE_MEM use at JMP_TBL( 25 );

begin JMP_PURGE_MEM ( NB_BITS, Z ); end PURGE_MEM;
pragma INLINE( PURGE_MEM );
--|___________________________________________________________________________________________________________

--|				EMPTY_HANDLE		(26)

--|___________________________________________________________________________________________________________
procedure EMPTY_HANDLE ( H :in out HDL ) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_EMPTY_HANDLE ( H :in out HDL );
  pragma INTERFACE ( ADA, JMP_EMPTY_HANDLE ); for JMP_EMPTY_HANDLE use at JMP_TBL( 26 );

begin JMP_EMPTY_HANDLE ( H ); end EMPTY_HANDLE;
pragma INLINE( EMPTY_HANDLE );
--|___________________________________________________________________________________________________________


  function  TO_A_BP_HDR 	is new UNCHECKED_CONVERSION ( HDL, A_BP_HDR );				--| POUR ACCES AUX PROPRIETES DE HDL DANS LES FONCTIONS SANS RENVOI SUIVANTES

--|___________________________________________________________________________________________________________

--|				HLOCK

--|___________________________________________________________________________________________________________
procedure HLOCK ( H :HDL ) is
begin
  TO_A_BP_HDR ( H ).all.ATTRS(LOCKED) := TRUE;
end HLOCK;
--|___________________________________________________________________________________________________________

--|				HUNLOCK

--|___________________________________________________________________________________________________________
procedure HUNLOCK ( H :HDL ) is
begin
  TO_A_BP_HDR ( H ).all.ATTRS(LOCKED) := FALSE;
end HUNLOCK;
--|___________________________________________________________________________________________________________

--|				HPURGE

--|___________________________________________________________________________________________________________
procedure HPURGE ( H :HDL ) is
begin
  TO_A_BP_HDR ( H ).all.ATTRS(PURGEABLE) := TRUE;
end HPURGE;
--|___________________________________________________________________________________________________________

--|				HNO_PURGE

--|___________________________________________________________________________________________________________
procedure HNO_PURGE ( H :HDL ) is
begin
  TO_A_BP_HDR ( H ).all.ATTRS(PURGEABLE) := FALSE;
end;
--|___________________________________________________________________________________________________________

--|				H_SET_R_BIT

--|___________________________________________________________________________________________________________
procedure H_SET_R_BIT ( H :HDL ) is
begin
  TO_A_BP_HDR ( H ).all.ATTRS(RESOURCE) := TRUE;
end H_SET_R_BIT;
--|___________________________________________________________________________________________________________

--|				H_CLR_R_BIT

--|___________________________________________________________________________________________________________
procedure H_CLR_R_BIT ( H :HDL ) is
begin
  TO_A_BP_HDR ( H ).all.ATTRS(RESOURCE) := FALSE;
end H_CLR_R_BIT;
--|___________________________________________________________________________________________________________

--|				H_GET_STATE

--|___________________________________________________________________________________________________________
function H_GET_STATE ( H :HDL ) return HDL_ATTRS is
begin
  return TO_A_BP_HDR ( H ).all.ATTRS;
end;
--|___________________________________________________________________________________________________________

--|				H_SET_STATE

--|___________________________________________________________________________________________________________
procedure H_SET_STATE ( H :HDL; FLAGS :HDL_ATTRS ) is
begin
  TO_A_BP_HDR ( H ).all.ATTRS := FLAGS;
end;
--|___________________________________________________________________________________________________________

--|				IS_RESOURCE;

--|___________________________________________________________________________________________________________
function IS_RESOURCE ( H :HDL ) return BOOLEAN is
  RESULT	:constant BOOLEAN	:=  TO_A_BP_HDR ( H ).all.ATTRS(RESOURCE);
begin 
  return RESULT;
end IS_RESOURCE;
--|___________________________________________________________________________________________________________

--|				SET_GROW_ZONE

--|___________________________________________________________________________________________________________
procedure SET_GROW_ZONE ( GROW_ZONE :ADDRESS; Z :ZONE:= GET_ZONE ) is
begin 
  Z.all.EZ.ARGP := GROW_ZONE;
end SET_GROW_ZONE;
--|___________________________________________________________________________________________________________

--|				GZ_SAVE_HND

--|___________________________________________________________________________________________________________
function GZ_SAVE_HND return HDL is									--| (29) LOT 6A : PAR LA TABLE ; DANS UNE APPLICATION,
												--| GZ_ROOT_HDL EST UNE COPIE QUI RESTAIT NULLE
  JMP_TBL : MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_GZ_SAVE_HND return HDL;
  pragma INTERFACE ( ADA, JMP_GZ_SAVE_HND ); for JMP_GZ_SAVE_HND use at JMP_TBL( 29 );

begin return JMP_GZ_SAVE_HND; end GZ_SAVE_HND;
pragma INLINE( GZ_SAVE_HND );

--|___________________________________________________________________________________________________________

--|				TOP_MEM			(27)

--|___________________________________________________________________________________________________________
function TOP_MEM return PTR is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_TOP_MEM return PTR;
  pragma INTERFACE ( ADA, JMP_TOP_MEM ); for JMP_TOP_MEM use at JMP_TBL( 27 );

begin return JMP_TOP_MEM; end TOP_MEM;

--|___________________________________________________________________________________________________________

--|				MOVE_HHI			(28)

--|___________________________________________________________________________________________________________
procedure MOVE_HHI ( H :HDL ) is

  JMP_TBL	: MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  procedure JMP_MOVE_HHI ( H :HDL );
  pragma INTERFACE ( ADA, JMP_MOVE_HHI ); for JMP_MOVE_HHI use at JMP_TBL( 28 );

begin JMP_MOVE_HHI ( H ); end MOVE_HHI;

--|=================================================================================================

				package body HANDLES is

--|=================================================================================================
          
  function TO_LOCAL_HDL is new UNCHECKED_CONVERSION ( MEMORY.HDL, HANDLES.HDL );
          
--|___________________________________________________________________________________________________________

--|				NEW_EMPTY_HANDLE

--|___________________________________________________________________________________________________________
function NEW_EMPTY_HANDLE return HDL is
begin
  return TO_LOCAL_HDL ( MEMORY.NEW_EMPTY_HANDLE );
end NEW_EMPTY_HANDLE;
--|___________________________________________________________________________________________________________

--|				NEW_HANDLE

--|___________________________________________________________________________________________________________
function NEW_HANDLE return HDL is
begin
  return TO_LOCAL_HDL ( MEMORY.NEW_HANDLE ( OBJET'SIZE ) );
end NEW_HANDLE;
--|___________________________________________________________________________________________________________

--|				DISPOS_HANDLE

--|___________________________________________________________________________________________________________
procedure DISPOS_HANDLE ( H :in out HDL ) is
  TEMP	: MEMORY.HDL	:= HANDLES.TO_HDL ( H );
begin
  MEMORY.DISPOS_HANDLE ( TEMP );
  H := null;
end DISPOS_HANDLE;
--|___________________________________________________________________________________________________________

--|				TO_HDL

--|___________________________________________________________________________________________________________
function TO_HDL ( H :HDL ) return MEMORY.HDL is
  function TO_MEM_HDL is new UNCHECKED_CONVERSION ( HANDLES.HDL, MEMORY.HDL );
begin
  return TO_MEM_HDL ( H ); 
end TO_HDL;
--|___________________________________________________________________________________________________________

--|				TO_HDL

--|___________________________________________________________________________________________________________
function TO_HDL ( H :MEMORY.HDL ) return HDL is
  function TO_SPEC_HDL is new UNCHECKED_CONVERSION ( MEMORY.HDL, HANDLES.HDL );
begin
  return TO_SPEC_HDL ( H ); 
end TO_HDL;
--|___________________________________________________________________________________________________________
          
--|=================================================================================================
				end HANDLES;

     
--|=================================================================================================

				package body TABLES is

--|-------------------------------------------------------------------------------------------------     
  type AINDICE		is access INDICE;							--| TYPE ET CONVERSION POUR ACCES SUBREPTICE AUX DISCRIMINANTS
  function EN_AINDICE	is new UNCHECKED_CONVERSION(ADDRESS, AINDICE);
      
  function TO_LOCAL_HDL 	is new UNCHECKED_CONVERSION ( MEMORY.HDL, TABLES.HDL );			--| POUR RENDRE UNE HDL TYPEE
  function TO_MEM_HDL   	is new UNCHECKED_CONVERSION ( TABLES.HDL, MEMORY.HDL );			--| POUR TRAITER UNE HDL NON TYPEE


--::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::

	function 		NEW_EMPTY_HANDLE		return HDL is

--|___________________________________________________________________________________________________________
begin
  return TO_LOCAL_HDL( MEMORY.NEW_EMPTY_HANDLE );
end	NEW_EMPTY_HANDLE;
--|___________________________________________________________________________________________________________


--::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::

	function		NEW_HANDLE	( NB_OF_ELEMENTS :NATURAL ) return HDL is

--|___________________________________________________________________________________________________________
  I_FIRST, I_LAST	: INDICE;
begin
  if NB_OF_ELEMENTS = 0 then
    I_FIRST := INDICE'VAL( INDICE'POS(INDICE'FIRST) + 1 ); I_LAST := INDICE'FIRST;			--| UNE TABLE AVEC ENTETE SANS TABLE, INVERSER LES BORNES POUR DONNER UNE TAILLE NULLE
  else
    I_FIRST := INDICE'FIRST;
    I_LAST  := INDICE'VAL( INDICE'POS(INDICE'FIRST) + NB_OF_ELEMENTS -1 );				--| UNE TABLE NON VIDE, CALCUL DES BORNES NORMALES
  end if;
            
  declare
    subtype OBJ	is OBJET (I_FIRST, I_LAST);							--| DECLARER LE TYPE CORRESPONDANT A L'OBJET ENTETE + TABLE
    H	: constant HDL	:= TO_LOCAL_HDL ( MEMORY.NEW_HANDLE( OBJ'SIZE ) );			--| FAIRE L'ALLOCATION DU BLOC DE TAILLE IDOINE
  begin
    EN_AINDICE( H.all.all.PREMIER'ADDRESS ).all := I_FIRST;						--| METTRE LA BORNE BASSE A SA VALEUR CORRECTE
    EN_AINDICE( H.all.all.DERNIER'ADDRESS ).all := I_LAST;						--| ET LA HAUTE
    return H;
  end;
end NEW_HANDLE; 
--|___________________________________________________________________________________________________________

--|				DISPOS_HANDLE

--|___________________________________________________________________________________________________________
procedure DISPOS_HANDLE ( H :in out HDL) is
  TEMP	: MEMORY.HDL	:= TO_MEM_HDL ( H );						--| ACCES HDL NON TYPEE
begin
  MEMORY.DISPOS_HANDLE ( TEMP );								--| DETRUIRE COMME NON TYPEE
  H := null;										--| ANNULATION DE HDL
end DISPOS_HANDLE;
--|___________________________________________________________________________________________________________

--|				TO_HDL    

--|___________________________________________________________________________________________________________
function TO_HDL ( H :HDL ) return MEMORY.HDL is
begin
  return TO_MEM_HDL( H );									--| SIMPLE CONVERSION
end TO_HDL;
--|___________________________________________________________________________________________________________

--|				TO_HDL

--|___________________________________________________________________________________________________________
function TO_HDL ( H :MEMORY.HDL ) return HDL is
  function TO_SPEC_HDL is new UNCHECKED_CONVERSION ( MEMORY.HDL, TABLES.HDL );
begin
  return TO_SPEC_HDL( H ); 
end TO_HDL;
--|___________________________________________________________________________________________________________
      
--|				RETAILLE DES ENTETES/TABLE
      
--|___________________________________________________________________________________________________________

--|				GET_HANDLE_SIZE

--|___________________________________________________________________________________________________________
function GET_HANDLE_SIZE ( H :HDL ) return NATURAL is
begin 
  if H = null or else H.all = null then								--| HDL INEXISTANTE OU VIDEE
    return 0;										--| TAILLE NULLE
  else
    return H.all.all.T'LENGTH;								--| TAILLE EN NOMBRE D ELEMENTS
  end if;        
end GET_HANDLE_SIZE;
--|___________________________________________________________________________________________________________

--|				SET_HANDLE_SIZE

--|___________________________________________________________________________________________________________
procedure SET_HANDLE_SIZE ( H :HDL; NB_OF_ELEMENTS :NATURAL ) is
  I_FIRST, I_LAST	: INDICE;									--| INDICES DE PREMIER ET DERNIER ELEMENTS
begin
  if H = null then return; end if;								--| PAS QUESTION DE TRAITER UNE HDL NULLE

  if NB_OF_ELEMENTS = 0 then									--| RETAILLE SANS ELEMENT
    I_FIRST := INDICE'VAL( INDICE'POS(INDICE'FIRST) + 1 ); I_LAST := INDICE'FIRST;			--| INVERSER LES BORNES POUR LA TABLE VIDE
  else											--| RETAILLE AVEC DES ELEMENTS
    I_FIRST := INDICE'FIRST; I_LAST := INDICE'VAL( INDICE'POS( I_FIRST ) + (NB_OF_ELEMENTS-1) );		--| BORNES NORMALES
  end if;

  declare
    subtype OBJ	is OBJET ( I_FIRST, I_LAST );							--| TYPE DE LA TABLE RETAILLEE
    TEMP		: MEMORY.HDL := TO_MEM_HDL ( H );						--| CONVERSION POUR L'OPERATION SUR HDL NON TYPEE
  begin
    MEMORY.SET_HANDLE_SIZE( TEMP, OBJ'SIZE );								--| LOT 6A : RETAILLE, OU ALLOCATION D'UNE POIGNEE VIDE (PURGEE) QUI
												--| GARDE SES ATTRIBUTS (REALLOC_HANDLE ETAIT REFUSE SI ELLE ETAIT
												--| VERROUILLEE, ET UNE RESSOURCE RECHARGEE N'ETAIT PLUS PURGEABLE)
    EN_AINDICE( H.all.all.PREMIER'ADDRESS ).all := I_FIRST;						--| METTRE LA BORNE BASSE A SA VALEUR CORRECTE
    EN_AINDICE( H.all.all.DERNIER'ADDRESS ).all := I_LAST;						--| ET LA HAUTE
  end;
end SET_HANDLE_SIZE;
--|___________________________________________________________________________________________________________

--|				REALLOC_HANDLE

--|___________________________________________________________________________________________________________
procedure REALLOC_HANDLE ( H :HDL; NB_OF_ELEMENTS :NATURAL ) is
  I_FIRST, I_LAST	:INDICE;									--| INDICES DE PREMIER ET DERNIER ELEMENTS
begin
  if H = null then return; end if;								--| PAS QUESTION DE TRAITER UNE HDL NULLE

  if NB_OF_ELEMENTS = 0 then									--| REALLOC SANS ELEMENT
    I_FIRST := INDICE'VAL( INDICE'POS(INDICE'FIRST) + 1 ); I_LAST := INDICE'FIRST;			--| INVERSER LES BORNES POUR LA TABLE VIDE : I_LAST PLUS PETITE VALEUR, I_FIRST PLUS GRANDE
  else											--| REALLOC AVEC DES ELEMENTS
    I_FIRST := INDICE'FIRST; I_LAST := INDICE'VAL( INDICE'POS( I_FIRST ) + (NB_OF_ELEMENTS-1) );		--| BORNES NORMALES
  end if;

  declare
    subtype OBJ	is OBJET ( I_FIRST, I_LAST );							--| TYPE DE LA TABLE A REALLOUER
    TEMP		: MEMORY.HDL := TO_MEM_HDL ( H );						--| CONVERSION POUR L'OPERATION SUR HDL NON TYPEE
  begin
    MEMORY.REALLOC_HANDLE ( TEMP, OBJ'SIZE );								--| LOT 6A : REALLOC_HANDLE LIBERE LUI-MEME LES ANCIENNES DONNEES ;
												--| DISPOS_HANDLE, AVANT, RENDAIT LE MAITRE A LA LISTE LIBRE
    EN_AINDICE( H.all.all.PREMIER'ADDRESS ).all := I_FIRST;						--| METTRE LA BORNE BASSE A SA VALEUR CORRECTE
    EN_AINDICE( H.all.all.DERNIER'ADDRESS ).all := I_LAST;						--| ET LA HAUTE
  end;
end;     
--|=================================================================================================
				end TABLES;


--|=================================================================================================

--|		PACKAGE BODY PTRS

package body PTRS is
--|=================================================================================================
         
  function TO_LOCAL_PTR is new UNCHECKED_CONVERSION ( MEMORY.PTR, PTRS.PTR );
  function TO_MEM_PTR   is new UNCHECKED_CONVERSION ( PTRS.PTR, MEMORY.PTR );
      
--|___________________________________________________________________________________________________________

--|	FUNCTION NEW_PTR

--|___________________________________________________________________________________________________________
function NEW_PTR return PTR is
begin
  return TO_LOCAL_PTR ( MEMORY.NEW_PTR ( OBJET'SIZE ) );						--| SIMPLE CONVERSION
end NEW_PTR;
--|___________________________________________________________________________________________________________

--|				DISPOS_PTR

--|___________________________________________________________________________________________________________
procedure DISPOS_PTR ( P :in out PTR ) is
begin
  MEMORY.DISPOS_PTR ( TO_MEM_PTR ( P ) );							--| DESTRUCTION DU PTR NON TYPE
  P := null;										--| ANNULATION DU PTR
end;
          
--|=================================================================================================
end PTRS;




--procedure MEMCPY ( DST, SRC :SYSTEM.ADDRESS; LEN :INTEGER );
--pragma EXPORT ( C, MEMCPY, "memmove" );							--| MEME EN NO_RUN_TIME GNAT RECLAME CA
--|___________________________________________________________________________________________________________

--|				MEMCPY

--|___________________________________________________________________________________________________________
-- procedure MEMCPY ( DST, SRC :SYSTEM.ADDRESS; LEN :INTEGER ) is
--   S	: UBYTE_ARRAY ( 1..LEN ); for S use at SRC;
--   D	: UBYTE_ARRAY ( 1..LEN ); for D use at DST;
--   use SYSTEM;
-- begin
--   if DST < SRC then
--     for I in 1..LEN loop
--       D(I) := S(I);
--     end loop;
--   else
--     for I in reverse 1..LEN loop
--       D(I) := S(I);
--     end loop;
--   end if;
-- end MEMCPY;
-- 
-- function MEMCMP ( PTR1, PTR2 :SYSTEM.ADDRESS; LEN :INTEGER ) return INTEGER;
-- pragma EXPORT ( C, MEMCMP, "memcmp" );							--| MEME EN NO_RUN_TIME GNAT RECLAME CA
--|___________________________________________________________________________________________________________

--|				MEMCMP

--|___________________________________________________________________________________________________________
-- function MEMCMP ( PTR1, PTR2 :SYSTEM.ADDRESS; LEN :INTEGER ) return INTEGER is
--   type SUITE_CARS is new CHAR_ARRAY ( 1 .. LEN );
--   CA1	:SUITE_CARS; for CA1 use at PTR1;
--   CA2	:SUITE_CARS; for CA2 use at PTR2;
-- begin
--   for I in 1..LEN loop
--     if CA1(I) < CA2(I) then return -1; end if;
--     if CA1(I) > CA2(I) then return +1; end if;
--   end loop;
--   return 0;
-- end MEMCMP;





  --|-----------------------------------------------------------------------------------------------
  --|	IMPL
  --|-----------------------------------------------------------------------------------------------
  package IMPL is

  --|-----------------------------------------------------------------------------------------------
  end IMPL;

  package body IMPL is separate;							--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--============================================================================================================
end MEMORY;
