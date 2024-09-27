
with SYSTEM, UNCHECKED_CONVERSION;
--======================================================================================================================

		package			TYPES			is

--======================================================================================================================

  type ADDRESS_WIDTH		is ( ARCH32, ARCH64 );						--| CELA A DES CONSEQUENCES POUR LE MEMORY_MANAGER EN PARTICULIER

  subtype CHAR			is CHARACTER;							--| RENOMMAGE

		-- TYPES LOGIQUES

  type BIT_FIELD			is array( INTEGER range <> ) of BOOLEAN;				--| BYTE ET WORD PEUVENT ETRE CONVERTIS EN BIT_FIELD
  type BYTE			is array( 0..7 )	         of BOOLEAN;	pragma PACK( BYTE );
									for BYTE'SIZE use 8;
  type WORD			is array( 0..15 )	         of BOOLEAN;	pragma PACK( WORD );
									for WORD'SIZE use 16;

		-- TYPES NUMERIQUES SIGNES

  type    SBYTE			is range -128..127;				for SBYTE'SIZE use 8;
  type    SHORT			is range -32768..32767;			for SHORT'SIZE use 16;
  subtype NATURAL_SHORT		is SHORT range 0..SHORT'LAST;
  subtype POSITIVE_SHORT		is SHORT range 1..SHORT'LAST;
  type    LONG			is range -2**31..2**31-1;			for LONG'SIZE  use 32;
  type    LONG_LONG			is range -2**63..2**63-1;			for LONG_LONG'SIZE  use 64;
  subtype NATURAL_LONG		is LONG range 0..LONG'LAST;
  subtype POSITIVE_LONG		is NATURAL_LONG range 1..LONG'LAST;

  function SHORT_OF			is new UNCHECKED_CONVERSION( WORD, SHORT );

		-- TYPES NUMERIQUES NON SIGNES

  type UBYTE			is range 0 .. 255;				for UBYTE'SIZE  use 8;
  type USHORT			is range 0 .. 65535;			for USHORT'SIZE use 16;
  type ULONG			is range 0 .. 2**32-1;			for ULONG'SIZE  use 32;
  type ULONG_LONG			is range 0 .. 2**63-1;			for ULONG_LONG'SIZE  use 64;

  function UBYTE_OF			is new UNCHECKED_CONVERSION( BYTE,   UBYTE );
  function BYTE_OF			is new UNCHECKED_CONVERSION( UBYTE,  BYTE );
  function WORD_OF			is new UNCHECKED_CONVERSION( USHORT, WORD );

  function "AND"			( B :BYTE; U :UBYTE )		return BYTE;
  function "OR"			( B :BYTE; U :UBYTE )		return BYTE;

		-- VIRGULE FIXE

  type FIXED			is new LONG;

		-- TABLEAUX

  type BYTE_ARRAY			is array( NATURAL range <> ) of BYTE;		pragma PACK( BYTE_ARRAY );
  type CHAR_ARRAY			is array( NATURAL range <> ) of CHAR;		pragma PACK( CHAR_ARRAY );
  type SHORT_ARRAY			is array( NATURAL range <> ) of SHORT;		pragma PACK( SHORT_ARRAY );
  type UBYTE_ARRAY			is array( NATURAL range <> ) of UBYTE;		pragma PACK( UBYTE_ARRAY );
  type USHORT_ARRAY			is array( NATURAL range <> ) of USHORT;		pragma PACK( USHORT_ARRAY );

  type STRING_PTR			is access STRING;
  type STRING_HANDLE		is access STRING_PTR;
  type CHAR_ARRAY_PTR		is access CHAR_ARRAY;

  type OS_TYPE			is array( 1..4 ) of CHAR;
  type RES_TYPE			is array( 1..4 ) of CHAR;

  type NULL_RECORD			is record null; end record;


  type STR255			is record								--| TYPE CHAINE COMPACTE (STYLE PASCAL) POUR ASSURER 256 OCTETS D'ENCOMBREMENT
				  LEN	: UBYTE;
				  S	: STRING( 1 .. 255 );
				end record;			pragma PACK( STR255 );
							for STR255'SIZE use 256*SYSTEM.STORAGE_UNIT;
		-- DEFINITIONS LIEES AU DISK_DRVR
   
  STD_BLK_SIZE			: constant	:= 512;
  subtype DISK_BLOC			is UBYTE_ARRAY( 1 .. STD_BLK_SIZE );

-- DEFINITIONS LIEES AU FILE MANAGER

  type FILNAM			is record								--| TYPE CHAINE COMPACTE (STYLE PASCAL) POUR ASSURER 32 OCTETS D'ENCOMBREMENT
				  LEN	: UBYTE;
				  S	: STRING( 1 .. 31 );
				end record;			pragma PACK( FILNAM );
							for FILNAM'SIZE use 32*SYSTEM.STORAGE_UNIT;

  function  COPY			( NAME :STRING )			return FILNAM;



  type EXCEPTION_CODE		is new SHORT;


		--| FONCTIONS DONT IL EST DECONSEILLE DE FAIRE USAGE MAIS INEVITABLES EN PROGRAMMATION SYSTEME

  type	INT	is range SYSTEM.MIN_INT .. SYSTEM.MAX_INT;

  function DIFF_ADDRESS		( A1, A2 :SYSTEM.ADDRESS )		return INT;			--| DIFFERENCE DE DEUX ADRESSES
  function OFFSET_ADDRESS		( A :SYSTEM.ADDRESS; OFFSET :INT )	return SYSTEM.ADDRESS;		--| ADRESSE DECALEE


  procedure stop;

--======================================================================================================================
end TYPES;