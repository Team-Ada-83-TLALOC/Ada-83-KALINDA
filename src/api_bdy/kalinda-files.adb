--|-------------------------------------------------------------------------------------------------
--|		FILES
--|-------------------------------------------------------------------------------------------------
separate( KALINDA )
package body FILES is
--|-------------------------------------------------------------------------------------------------

  subtype FILES_TOC	is DISPATCH.TOC ( 0..45 );			--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE FILES

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE FILES.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

--|#################################################################################################
--|	FUNCTION "="
function "=" ( F1, F2 :FILE_TYPE ) return BOOLEAN is
begin
  return F1.VOL = F2.VOL and F1.IDX = F2.IDX;
end;

--|#################################################################################################

-- OPERATIONS SUR LES VOLUMES

--|#################################################################################################
--|		PROCEDURE FORMAT			(1)
procedure FORMAT ( PER :PERIPHERAL; VOL_NAME :STRING ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_FORMAT ( PER :PERIPHERAL; VOL_NAME :STRING );
  pragma INTERFACE ( ADA, JMP_FORMAT ); for JMP_FORMAT use at JMP_TBL( 1 );

begin JMP_FORMAT ( PER, VOL_NAME ); end FORMAT;
pragma INLINE( FORMAT );
--|#################################################################################################
--|		FUNCTION MOUNT			(2)
function MOUNT ( PER :PERIPHERAL ) return VOLUME is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_MOUNT ( PER :PERIPHERAL ) return VOLUME;
  pragma INTERFACE ( ADA, JMP_MOUNT ); for JMP_MOUNT use at JMP_TBL( 2 );

begin return JMP_MOUNT ( PER ); end MOUNT;
pragma INLINE( MOUNT );
--|#################################################################################################
--|		PROCEDURE FLUSH_VOL			(3)
procedure FLUSH_VOL ( VOL :VOLUME ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_FLUSH_VOL ( VOL :VOLUME );
  pragma INTERFACE ( ADA, JMP_FLUSH_VOL ); for JMP_FLUSH_VOL use at JMP_TBL( 3 );

begin JMP_FLUSH_VOL ( VOL ); end FLUSH_VOL;
pragma INLINE( FLUSH_VOL );
--|#################################################################################################
--|		PROCEDURE UNMOUNT			(4)
procedure UNMOUNT ( VOL :in out VOLUME ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_UNMOUNT ( VOL :in out VOLUME );
  pragma INTERFACE ( ADA, JMP_UNMOUNT ); for JMP_UNMOUNT use at JMP_TBL( 4 );

begin JMP_UNMOUNT ( VOL ); end UNMOUNT;
pragma INLINE( UNMOUNT );
--|#################################################################################################
--|		PROCEDURE OFFLINE			(5)
procedure OFFLINE ( VOL :VOLUME ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_OFFLINE ( VOL :VOLUME );
  pragma INTERFACE ( ADA, JMP_OFFLINE ); for JMP_OFFLINE use at JMP_TBL( 5 );

begin JMP_OFFLINE ( VOL ); end OFFLINE;
pragma INLINE( OFFLINE );
--|#################################################################################################
--|		PROCEDURE EJECT			(6)
procedure EJECT ( VOL :VOLUME ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_EJECT ( VOL :VOLUME );
  pragma INTERFACE ( ADA, JMP_EJECT ); for JMP_EJECT use at JMP_TBL( 6 );

begin JMP_EJECT ( VOL ); end EJECT;
pragma INLINE( EJECT );
--|#################################################################################################
--|		PROCEDURE SET_EXTERNAL_DATA		(7)
procedure SET_EXTERNAL_DATA ( DATA :ADDRESS; FOR_VOLUME :VOLUME ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_SET_EXTERNAL_DATA ( DATA :ADDRESS; FOR_VOLUME :VOLUME );
  pragma INTERFACE ( ADA, JMP_SET_EXTERNAL_DATA ); for JMP_SET_EXTERNAL_DATA use at JMP_TBL( 7 );

begin JMP_SET_EXTERNAL_DATA ( DATA, FOR_VOLUME ); end SET_EXTERNAL_DATA;
pragma INLINE( SET_EXTERNAL_DATA );
--|#################################################################################################
--|		FUNCTION GET_EXTERNAL_DATA		(8)
function GET_EXTERNAL_DATA ( OF_VOLUME :VOLUME ) return ADDRESS is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_GET_EXTERNAL_DATA ( OF_VOLUME :VOLUME ) return ADDRESS;
  pragma INTERFACE ( ADA, JMP_GET_EXTERNAL_DATA ); for JMP_GET_EXTERNAL_DATA use at JMP_TBL( 8 );

begin return JMP_GET_EXTERNAL_DATA ( OF_VOLUME ); end GET_EXTERNAL_DATA;
pragma INLINE( GET_EXTERNAL_DATA );
--|#################################################################################################

-- ACCES AUX VOLUMES

--|#################################################################################################
--|		FUNCTION FIRST_VOLUME		(9)
function FIRST_VOLUME return VOLUME is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_FIRST_VOLUME return VOLUME;
  pragma INTERFACE ( ADA, JMP_FIRST_VOLUME ); for JMP_FIRST_VOLUME use at JMP_TBL( 9 );

begin return JMP_FIRST_VOLUME; end FIRST_VOLUME;
pragma INLINE( FIRST_VOLUME );
--|#################################################################################################
--|		FUNCTION NEXT_VOL			(10)
function NEXT_VOL ( TO_VOLUME :VOLUME ) return VOLUME is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_NEXT_VOL ( TO_VOLUME :VOLUME ) return VOLUME;
  pragma INTERFACE ( ADA, JMP_NEXT_VOL ); for JMP_NEXT_VOL use at JMP_TBL( 10 );

begin return JMP_NEXT_VOL ( TO_VOLUME ); end NEXT_VOL;
pragma INLINE( NEXT_VOL );

--|#################################################################################################
--|		FUNCTION VOLNAMED			(11)
function VOLNAMED ( NOM :STRING ) return VOLUME is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_VOLNAMED ( NOM :STRING ) return VOLUME;
  pragma INTERFACE ( ADA, JMP_VOLNAMED ); for JMP_VOLNAMED use at JMP_TBL( 11 );

begin return JMP_VOLNAMED ( NOM ); end VOLNAMED;
pragma INLINE( VOLNAMED );

--|#################################################################################################
--|		FUNCTION PARVOL			(12)
function PARVOL ( OFFOLDER :FOLDER) return VOLUME is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_PARVOL ( OFFOLDER :FOLDER ) return VOLUME;
  pragma INTERFACE ( ADA, JMP_PARVOL ); for JMP_PARVOL use at JMP_TBL( 12 );

begin return JMP_PARVOL ( OFFOLDER ); end PARVOL;
pragma INLINE( PARVOL );
--|#################################################################################################

-- INFORMATIONS SUR LES VOLUMES

--|#################################################################################################
--|		PROCEDURE NAME_OF_VOL		(13)
procedure NAME_OF_VOL ( VOL :VOLUME; NAME :in out FILNAM ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_NAME_OF_VOL ( VOL :VOLUME; NAME :in out FILNAM );
  pragma INTERFACE ( ADA, JMP_NAME_OF_VOL ); for JMP_NAME_OF_VOL use at JMP_TBL( 13 );

begin JMP_NAME_OF_VOL ( VOL, NAME ); end NAME_OF_VOL;
pragma INLINE( NAME_OF_VOL );
--|#################################################################################################
--|		FUNCTION VOL_PERIPHERAL		(14)
function VOL_PERIPHERAL ( OF_VOLUME : VOLUME ) return DEVICES.PERIPHERAL is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_VOL_PERIPHERAL ( OF_VOLUME : VOLUME ) return DEVICES.PERIPHERAL;
  pragma INTERFACE ( ADA, JMP_VOL_PERIPHERAL ); for JMP_VOL_PERIPHERAL use at JMP_TBL( 14 );

begin return JMP_VOL_PERIPHERAL ( OF_VOLUME ); end VOL_PERIPHERAL;
pragma INLINE( VOL_PERIPHERAL );

--|#################################################################################################
--|		FUNCTION ROOT_FOLDER		(15)
function ROOT_FOLDER ( OF_VOLUME : VOLUME ) return FOLDER is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_ROOT_FOLDER ( OF_VOLUME : VOLUME ) return FOLDER;
  pragma INTERFACE ( ADA, JMP_ROOT_FOLDER ); for JMP_ROOT_FOLDER use at JMP_TBL( 15 );

begin return JMP_ROOT_FOLDER ( OF_VOLUME ); end ROOT_FOLDER;
pragma INLINE( ROOT_FOLDER );
--|#################################################################################################

-- OPERATIONS SUR LES FICHIERS

--|#################################################################################################
--|		PROCEDURE CREATE			(16)
procedure CREATE ( PATH_NAME :STRING; FROM_FOLDER :FOLDER := NO_FOLDER ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_CREATE ( PATH_NAME :STRING; FROM_FOLDER :FOLDER := NO_FOLDER );
  pragma INTERFACE ( ADA, JMP_CREATE ); for JMP_CREATE use at JMP_TBL( 16 );

begin JMP_CREATE ( PATH_NAME, FROM_FOLDER ); end CREATE;
pragma INLINE( CREATE );
--|#################################################################################################
--|		PROCEDURE OPEN			(17)
procedure OPEN ( FILE :in out FILE_TYPE; MODE :FILE_MODE; NAME :STRING; FORM :STRING:= ""; FROM_FOLDER :FOLDER := NO_FOLDER) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_OPEN ( FILE :in out FILE_TYPE; MODE :FILE_MODE; NAME :STRING; FORM :STRING:= ""; FROM_FOLDER :FOLDER := NO_FOLDER);
  pragma INTERFACE ( ADA, JMP_OPEN ); for JMP_OPEN use at JMP_TBL( 17 );

begin JMP_OPEN ( FILE, MODE, NAME, FORM, FROM_FOLDER ); end OPEN;
pragma INLINE( OPEN );
--|#################################################################################################
--|		PROCEDURE CLOSE			(18)
procedure CLOSE ( FILE :in out FILE_TYPE ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_CLOSE ( FILE :in out FILE_TYPE );
  pragma INTERFACE ( ADA, JMP_CLOSE ); for JMP_CLOSE use at JMP_TBL( 18 );

begin JMP_CLOSE ( FILE ); end CLOSE;
pragma INLINE( CLOSE );
--|#################################################################################################
--|		PROCEDURE CAT_DELETE		(19)
procedure CAT_DELETE ( PATH_NAME :STRING; FROM_FOLDER :in out FOLDER ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_CAT_DELETE ( PATH_NAME :STRING; FROM_FOLDER :in out FOLDER );
  pragma INTERFACE ( ADA, JMP_CAT_DELETE ); for JMP_CAT_DELETE use at JMP_TBL( 19 );

begin JMP_CAT_DELETE ( PATH_NAME, FROM_FOLDER ); end CAT_DELETE;
pragma INLINE( CAT_DELETE );
--|#################################################################################################
--|		PROCEDURE DELETE			(20)
procedure DELETE ( FILE :in out FILE_TYPE ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_DELETE ( FILE :in out FILE_TYPE );
  pragma INTERFACE ( ADA, JMP_DELETE ); for JMP_DELETE use at JMP_TBL( 20 );

begin JMP_DELETE ( FILE ); end DELETE;
pragma INLINE( DELETE );
--|#################################################################################################
--|		FUNCTION INDEX			(21)
function INDEX ( FILE :FILE_TYPE ) return NATURAL is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_INDEX ( FILE :FILE_TYPE ) return NATURAL;
  pragma INTERFACE ( ADA, JMP_INDEX ); for JMP_INDEX use at JMP_TBL( 21 );

begin return JMP_INDEX ( FILE ); end INDEX;
pragma INLINE( INDEX );
--|#################################################################################################
--|		PROCEDURE SET_INDEX			(22)
procedure SET_INDEX ( FILE :FILE_TYPE; TO :NATURAL ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_SET_INDEX ( FILE :FILE_TYPE; TO :NATURAL );
  pragma INTERFACE ( ADA, JMP_SET_INDEX ); for JMP_SET_INDEX use at JMP_TBL( 22 );

begin JMP_SET_INDEX ( FILE, TO ); end SET_INDEX;
pragma INLINE( SET_INDEX );
--|#################################################################################################
--|		FUNCTION SIZE			(23)
function SIZE ( FILE :FILE_TYPE ) return NATURAL is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_SIZE ( FILE :FILE_TYPE ) return NATURAL;
  pragma INTERFACE ( ADA, JMP_SIZE ); for JMP_SIZE use at JMP_TBL( 23 );

begin return JMP_SIZE ( FILE ); end SIZE;
pragma INLINE( SIZE );
--|#################################################################################################
--|		PROCEDURE SET_SIZE			(24)
procedure SET_SIZE ( FILE :FILE_TYPE; LEOF :NATURAL ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_SET_SIZE ( FILE :FILE_TYPE; LEOF :NATURAL );
  pragma INTERFACE ( ADA, JMP_SET_SIZE ); for JMP_SET_SIZE use at JMP_TBL( 24 );

begin JMP_SET_SIZE ( FILE, LEOF ); end SET_SIZE;
pragma INLINE( SET_SIZE );
--|#################################################################################################
--|		FUNCTION MODE			(25)
function MODE ( FILE :in FILE_TYPE ) return FILE_MODE is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_MODE ( FILE :in FILE_TYPE )	return FILE_MODE;
  pragma INTERFACE ( ADA, JMP_MODE ); for JMP_MODE use at JMP_TBL( 25 );

begin return JMP_MODE ( FILE ); end MODE;
pragma INLINE( MODE );
--|#################################################################################################
--|		FUNCTION NAME			(26)
function NAME ( FILE :in FILE_TYPE ) return STRING_HDL is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_NAME ( FILE :in FILE_TYPE ) return STRING_HDL;
  pragma INTERFACE ( ADA, JMP_NAME ); for JMP_NAME use at JMP_TBL( 26 );

begin return JMP_NAME ( FILE ); end NAME;
pragma INLINE( NAME );
--|#################################################################################################
--|		FUNCTION FORM			(27)
function FORM ( FILE :in FILE_TYPE ) return STRING_HDL is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_FORM ( FILE :in FILE_TYPE ) return STRING_HDL;
  pragma INTERFACE ( ADA, JMP_FORM ); for JMP_FORM use at JMP_TBL( 27 );

begin return JMP_FORM ( FILE ); end FORM;
pragma INLINE( FORM );
--|#################################################################################################
--|		FUNCTION IS_OPEN			(28)
function IS_OPEN ( FILE :in FILE_TYPE ) return BOOLEAN is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_IS_OPEN ( FILE :in FILE_TYPE ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_IS_OPEN ); for JMP_IS_OPEN use at JMP_TBL( 28 );

begin return JMP_IS_OPEN ( FILE ); end IS_OPEN;
pragma INLINE( IS_OPEN );
--|#################################################################################################
--|		PROCEDURE ALLOCATE			(29)
procedure ALLOCATE ( FILE :FILE_TYPE; SIZE :in out POSITIVE; CONTIGUS :BOOLEAN:= FALSE ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_ALLOCATE ( FILE :FILE_TYPE; SIZE :in out POSITIVE; CONTIGUS :BOOLEAN:= FALSE );
  pragma INTERFACE ( ADA, JMP_ALLOCATE ); for JMP_ALLOCATE use at JMP_TBL( 29 );

begin JMP_ALLOCATE ( FILE, SIZE, CONTIGUS ); end ALLOCATE;
pragma INLINE( ALLOCATE );
--|#################################################################################################
--|		PROCEDURE FLUSH_FILE		(30)
procedure FLUSH_FILE ( FILE :FILE_TYPE ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_FLUSH_FILE ( FILE :FILE_TYPE );
  pragma INTERFACE ( ADA, JMP_FLUSH_FILE ); for JMP_FLUSH_FILE use at JMP_TBL( 30 );

begin JMP_FLUSH_FILE ( FILE ); end FLUSH_FILE;
pragma INLINE( FLUSH_FILE );
--|#################################################################################################
--|		FUNCTION VOLOF			(31)
function VOLOF ( FILE :FILE_TYPE ) return VOLUME is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_VOLOF ( FILE :FILE_TYPE ) return VOLUME;
  pragma INTERFACE ( ADA, JMP_VOLOF ); for JMP_VOLOF use at JMP_TBL( 31 );

begin return JMP_VOLOF ( FILE ); end VOLOF;
pragma INLINE( VOLOF );
--|#################################################################################################
--|		PROCEDURE FILE_INPUT		(32)
procedure FILE_INPUT ( FILE :FILE_TYPE; SIZE :POSITIVE; A :ADDRESS ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_FILE_INPUT ( FILE :FILE_TYPE; SIZE :POSITIVE; A :ADDRESS );
  pragma INTERFACE ( ADA, JMP_FILE_INPUT ); for JMP_FILE_INPUT use at JMP_TBL( 32 );

begin JMP_FILE_INPUT ( FILE, SIZE, A ); end FILE_INPUT;
pragma INLINE( FILE_INPUT );
--|#################################################################################################
--|		PROCEDURE FILE_OUTPUT		(33)
procedure FILE_OUTPUT ( FILE :FILE_TYPE; SIZE :POSITIVE; A :ADDRESS ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_FILE_OUTPUT ( FILE :FILE_TYPE; SIZE :POSITIVE; A :ADDRESS );
  pragma INTERFACE ( ADA, JMP_FILE_OUTPUT ); for JMP_FILE_OUTPUT use at JMP_TBL( 33 );

begin JMP_FILE_OUTPUT ( FILE, SIZE, A ); end FILE_OUTPUT;
pragma INLINE( FILE_OUTPUT );

--|#################################################################################################
--|	PROCEDURE INPUT
procedure INPUT ( FILE :FILE_TYPE; A :out ANYTHING ) is
begin
  FILE_INPUT ( FILE, A'SIZE, A'ADDRESS );
end INPUT;
--|#################################################################################################
--|	PROCEDURE OUTPUT
procedure OUTPUT ( FILE :FILE_TYPE; A :ANYTHING ) is
begin
  FILE_OUTPUT ( FILE, A'SIZE, A'ADDRESS );
end OUTPUT;
--|#################################################################################################

-- MOUVEMENTS DE DOSSIERS ET FICHIERS

--|#################################################################################################
--|		FUNCTION ACCESS_FOLDER		(34)
function ACCESS_FOLDER ( PATH_NAME :STRING; FROM_FOLDER :FOLDER ) return FOLDER is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_ACCESS_FOLDER ( PATH_NAME :STRING; FROM_FOLDER :FOLDER ) return FOLDER;
  pragma INTERFACE ( ADA, JMP_ACCESS_FOLDER ); for JMP_ACCESS_FOLDER use at JMP_TBL( 34 );

begin return JMP_ACCESS_FOLDER ( PATH_NAME, FROM_FOLDER ); end ACCESS_FOLDER;
pragma INLINE( ACCESS_FOLDER );
--|#################################################################################################
--|		PROCEDURE RENAME			(35)
procedure RENAME ( OLD_NAME, NEW_NAME :STRING; FROMFOLDER :FOLDER ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_RENAME ( OLD_NAME, NEW_NAME :STRING; FROMFOLDER :FOLDER );
  pragma INTERFACE ( ADA, JMP_RENAME ); for JMP_RENAME use at JMP_TBL( 35 );

begin JMP_RENAME ( OLD_NAME, NEW_NAME, FROMFOLDER ); end RENAME;
pragma INLINE( RENAME );
--|#################################################################################################
--|		PROCEDURE CAT_MOVE			(36)
procedure CAT_MOVE ( NOM :STRING; FROMFOLDER :FOLDER; TOFOLDER :FOLDER ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_CAT_MOVE ( NOM :STRING; FROMFOLDER :FOLDER; TOFOLDER :FOLDER );
  pragma INTERFACE ( ADA, JMP_CAT_MOVE ); for JMP_CAT_MOVE use at JMP_TBL( 36 );

begin JMP_CAT_MOVE ( NOM, FROMFOLDER, TOFOLDER ); end CAT_MOVE;
pragma INLINE( CAT_MOVE );
--|#################################################################################################

-- OPERATIONS SPECIALES VOLUMES

--|#################################################################################################
--|		FUNCTION GET_VOL_INFO		(37)
function GET_VOL_INFO ( OFVOLUME :VOLUME ) return VOL_INFO is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_GET_VOL_INFO ( OFVOLUME :VOLUME ) return VOL_INFO;
  pragma INTERFACE ( ADA, JMP_GET_VOL_INFO ); for JMP_GET_VOL_INFO use at JMP_TBL( 37 );

begin return JMP_GET_VOL_INFO ( OFVOLUME ); end GET_VOL_INFO;
pragma INLINE( GET_VOL_INFO );
--|#################################################################################################
--|		PROCEDURE SET_VOL_INFO		(38)
procedure SET_VOL_INFO ( VI :VOL_INFO; FORVOLUME :VOLUME ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_SET_VOL_INFO ( VI :VOL_INFO; FORVOLUME :VOLUME );
  pragma INTERFACE ( ADA, JMP_SET_VOL_INFO ); for JMP_SET_VOL_INFO use at JMP_TBL( 38 );

begin JMP_SET_VOL_INFO ( VI, FORVOLUME ); end SET_VOL_INFO;
pragma INLINE( SET_VOL_INFO );
--|#################################################################################################
--|		PROCEDURE PRINTTREES		(39)
procedure PRINTTREES ( V :VOLUME ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_PRINTTREES ( V :VOLUME );
  pragma INTERFACE ( ADA, JMP_PRINTTREES ); for JMP_PRINTTREES use at JMP_TBL( 39 );

begin JMP_PRINTTREES ( V ); end PRINTTREES;
pragma INLINE( PRINTTREES );
--|#################################################################################################

-- OPERATIONS SPECIALES FICHIERS

--|#################################################################################################
--|		PROCEDURE GET_F_INFO		(40)
procedure GET_F_INFO ( PATH_NAME :STRING; FROM_FOLDER :FOLDER; FI :in out FINFO ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_GET_F_INFO ( PATH_NAME :STRING; FROM_FOLDER :FOLDER; FI :in out FINFO );
  pragma INTERFACE ( ADA, JMP_GET_F_INFO ); for JMP_GET_F_INFO use at JMP_TBL( 40 );

begin JMP_GET_F_INFO ( PATH_NAME, FROM_FOLDER, FI ); end GET_F_INFO;
pragma INLINE( GET_F_INFO );
--|#################################################################################################
--|		PROCEDURE SET_F_INFO		(41)
procedure SET_F_INFO ( PATH_NAME :STRING; FROM_FOLDER :FOLDER; FI :FINFO ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_SET_F_INFO ( PATH_NAME :STRING; FROM_FOLDER :FOLDER; FI :FINFO );
  pragma INTERFACE ( ADA, JMP_SET_F_INFO ); for JMP_SET_F_INFO use at JMP_TBL( 41 );

begin JMP_SET_F_INFO ( PATH_NAME, FROM_FOLDER, FI ); end SET_F_INFO;
pragma INLINE( SET_F_INFO );
--|#################################################################################################
--|		FUNCTION GET_CAT_INFO		(42)
function GET_CAT_INFO ( PATH_NAME :STRING; FROM_FOLDER :FOLDER; INDEX :NATURAL:= 0 ) return CATINFO is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_GET_CAT_INFO ( PATH_NAME :STRING; FROM_FOLDER :FOLDER; INDEX :NATURAL:= 0 ) return CATINFO;
  pragma INTERFACE ( ADA, JMP_GET_CAT_INFO ); for JMP_GET_CAT_INFO use at JMP_TBL( 42 );

begin return JMP_GET_CAT_INFO ( PATH_NAME, FROM_FOLDER, INDEX ); end GET_CAT_INFO;
pragma INLINE( GET_CAT_INFO );
--|#################################################################################################
--|		PROCEDURE SET_CAT_INFO		(43)
procedure SET_CAT_INFO ( PATH_NAME :STRING; FROM_FOLDER :FOLDER; THE_CATINFO :CATINFO ) is

  JMP_TBL	: FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_SET_CAT_INFO ( PATH_NAME :STRING; FROM_FOLDER :FOLDER; THE_CATINFO :CATINFO );
  pragma INTERFACE ( ADA, JMP_SET_CAT_INFO ); for JMP_SET_CAT_INFO use at JMP_TBL( 43 );

begin JMP_SET_CAT_INFO ( PATH_NAME, FROM_FOLDER, THE_CATINFO ); end SET_CAT_INFO;
pragma INLINE( SET_CAT_INFO );
--|#################################################################################################
--|                 FUNCTION SAME_FILE                      (44)
function SAME_FILE ( F1, F2 :FILE_TYPE ) return BOOLEAN is

  JMP_TBL : FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  function JMP_SAME_FILE ( F1, F2 :FILE_TYPE ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_SAME_FILE ); for JMP_SAME_FILE use at JMP_TBL( 44 );

begin return JMP_SAME_FILE ( F1, F2 ); end SAME_FILE;
pragma INLINE( SAME_FILE );
--|#################################################################################################
--|                 PROCEDURE CLOSE_FILES_OF                (45)
procedure CLOSE_FILES_OF ( OWNER :NOYAU.TSK ) is

  JMP_TBL : FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_CLOSE_FILES_OF ( OWNER :NOYAU.TSK );
  pragma INTERFACE ( ADA, JMP_CLOSE_FILES_OF ); for JMP_CLOSE_FILES_OF use at JMP_TBL( 45 );

begin JMP_CLOSE_FILES_OF ( OWNER ); end CLOSE_FILES_OF;
pragma INLINE( CLOSE_FILES_OF );





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|-------------------------------------------------------------------------------------------------
end FILES;

