
with TEXT_IO, DIRECT_IO, ASM_CODE, TYPES;
use  TYPES;
--======================================================================================================================
												--| VERSION LINUX
	package body			FLOPPY_DRVR				is

--======================================================================================================================

  package BLOC_IO		is new DIRECT_IO( TYPES.DISK_BLOC );
  use BLOC_IO;

  FDISK_A			: BLOC_IO.FILE_TYPE;
  FLOPPY_CAPACITY		: constant POSITIVE_COUNT	:= 100 * 1024 * 1024 / 512;

  DISK_INSERTED		: BOOLEAN	:= FALSE;

  task DETECTE_INSERTION_EJECTION;
  task body DETECTE_INSERTION_EJECTION is
    use TEXT_IO, EVENTS;
    COMMANDE	: STRING( 1 .. 64 );
    L_LUE		: NATURAL;
    I_DEB, I_FIN	: NATURAL;
  begin
    loop
      if not DISK_INSERTED then
        PUT( "DISK (I(nsert) nom > " ) ; GET_LINE( COMMANDE, L_LUE );
        if COMMANDE( 1 ) = 'i' or COMMANDE( 1 ) = 'I' then
          I_DEB := 2;     while COMMANDE( I_DEB ) = ' ' loop I_DEB := I_DEB + 1; end loop;
          I_FIN := I_DEB; while I_FIN < L_LUE and then COMMANDE( I_FIN ) /= ' ' loop I_FIN := I_FIN + 1; end loop;
          begin
            BLOC_IO.OPEN( FDISK_A, INOUT_FILE, COMMANDE( I_DEB .. I_FIN ) );
          exception
            when BLOC_IO.NAME_ERROR =>
              BLOC_IO.CREATE( FDISK_A, INOUT_FILE, COMMANDE( I_DEB .. I_FIN ) );
              BLOC_IO.WRITE( FDISK_A, (others=>16#FF#), FLOPPY_CAPACITY );					--| ALLONGER LE FICHIER A SA TAILLE
          end;
          DISK_INSERTED := TRUE;
          EVENTS.POST_EVENT( DISK_EVENT, 0, null );
        end if;
      end if;
      exit when not ASM_CODE.INTERRUPTIONS_ON and ASM_CODE.HALTED;
      delay( 1.0 );
    end loop;
    BLOC_IO.CLOSE( FDISK_A );
  end DETECTE_INSERTION_EJECTION;

					-----------
	procedure				FLOPPY_OPEN			( PIL :DRIVER )

is
  FLGS		: DRVR_FLAGS	:= DEVICES.GET_FLAGS( PIL );						--| LIRE LES INDICATEURS DU PILOTE
begin
  FLGS( OPEN ) := TRUE;										--| INDIQUER L'OUVERTURE
  SET_FLAGS( OF_DRIVER => PIL, FLAGS=> FLGS );								--| REMETTRE LES INDICATEURS MODIFIES
  FLOPPY_A := NEW_PERIPHERAL( PIL );									--| ALLOUER UN PERIPHERIQUE LECTEUR FLOPPY_A POUR LE PILOTE
  SET_NAME( FLOPPY_A, "FLOPPY_A" );									--| LE NOMMER

end	FLOPPY_OPEN;
	--------------------------------------------------------------------------------------------------------------


					------------
	procedure				FLOPPY_CLOSE			( PIL :DRIVER )

is
  FLGS		: DRVR_FLAGS	:= DEVICES.GET_FLAGS( PIL );						--| LIRE LES INDICATEURS DU PILOTE
begin
  FLGS( OPEN ) := FALSE;										--| INDIQUER LA FERMETURE
  SET_FLAGS( OF_DRIVER =>PIL, FLAGS =>FLGS );								--| REMETTRE LES INDICATEURS MODIFIES

  begin
    BLOC_IO.CLOSE( FDISK_A );
  exception
    when NAME_ERROR => null;
  end;

end	FLOPPY_CLOSE;
	--------------------------------------------------------------------------------------------------------------


					-------------
	procedure				FLOPPY_STATUS			( P	:PERIPHERAL;
									  STAT	:ADDRESS)
is
begin
  null;

end	FLOPPY_STATUS;
	--------------------------------------------------------------------------------------------------------------


					--------------
	procedure				FLOPPY_CONTROL			( P	:PERIPHERAL;
									  CMD	:LONG;
									  PARAM	:ADDRESS )
is
begin
  null;

end	FLOPPY_CONTROL;
	--------------------------------------------------------------------------------------------------------------


					-----------
	procedure				FLOPPY_READ			( P	:PERIPHERAL;
									  DATA	:ADDRESS;
									  POS,			--| ATTENTION : POS EST EN BLOCS ET COUNT EST EN OCTETS
									  COUNT	:POSITIVE )
is
  POSITION		: POSITIVE_COUNT		:= POSITIVE_COUNT( POS );				--| POSITION SUR LE FICHIER DISQUE
  RESTE_A_LIRE		: NATURAL			:= COUNT;						--| NOMBRE D OCTETS RESTANT A LIRE
  ADR_DST			: ADDRESS			:= DATA;						--| ADRESSE DESTINATION DU TRANSFERT
begin

  while RESTE_A_LIRE >= STD_BLK_SIZE loop
    declare
      BLK_DST		: DISK_BLOC;		for BLK_DST use at ADR_DST;
    begin
      BLOC_IO.READ( FDISK_A, BLK_DST, POSITION );
    end;
    ADR_DST      := OFFSET_ADDRESS( ADR_DST, STD_BLK_SIZE );						--| MONTER L ADRESSE DESTINATION
    POSITION     := POSITION + 1;									--| PASSER AU BLOC DISQUE SUIVANT
    RESTE_A_LIRE := RESTE_A_LIRE - STD_BLK_SIZE;								--| DIMINUER LE RESTE A LIRE
  end loop;

  if RESTE_A_LIRE > 0 then										--| RELIQUAT EVENTUEL
    declare
      BLK_TAMPON			: DISK_BLOC;								--| TAMPON POUR RECEVOIR LE BLOC ENTIER LU DU FICHIER
      subtype SOUS_BLOC		is UBYTE_ARRAY( 1 .. RESTE_A_LIRE );
      BLK_DST_RELIQUAT		: SOUS_BLOC;			for BLK_DST_RELIQUAT use at ADR_DST;	--| MODELE DESTINATION
    begin
      BLOC_IO.READ( FDISK_A, BLK_TAMPON, POSITION );							--| LIRE LE BLOC DISQUE AU TAMPON
      BLK_DST_RELIQUAT( 1 .. RESTE_A_LIRE ) := BLK_TAMPON( 1 .. RESTE_A_LIRE );					--| TRANSFERER LE NECESSAIRE
    end;
  end if;

end	FLOPPY_READ;
	--------------------------------------------------------------------------------------------------------------


					------------
	procedure				FLOPPY_WRITE			( P	:PERIPHERAL;
									  DATA	:ADDRESS;
									  POS,
									  COUNT	:POSITIVE )
is
  POSITION		: POSITIVE_COUNT		:= POSITIVE_COUNT( POS );				--| POSITION SUR LE FICHIER DISQUE
  RESTE_A_ECRIRE		: NATURAL			:= COUNT;						--| NOMBRE D OCTETS RESTANT A ECRIRE
  ADR_SRC			: ADDRESS			:= DATA;						--| ADRESSE SOURCE DU TRANSFERT
begin

  while RESTE_A_ECRIRE >= STD_BLK_SIZE loop
    declare
      BLK_SRC		: DISK_BLOC;		for BLK_SRC use at ADR_SRC;
    begin
      BLOC_IO.WRITE( FDISK_A, BLK_SRC, POSITION );							--| ECRIRE LE BLOC DISQUE AU FICHIER
    end;
    ADR_SRC      := OFFSET_ADDRESS( ADR_SRC, STD_BLK_SIZE );						--| MONTER L ADRESSE DESTINATION
    POSITION     := POSITION + 1;									--| PASSER AU BLOC DISQUE SUIVANT
    RESTE_A_ECRIRE := RESTE_A_ECRIRE - STD_BLK_SIZE;								--| DIMINUER LE RESTE A LIRE
  end loop;

  if RESTE_A_ECRIRE > 0 then										--| RELIQUAT EVENTUEL
    declare
      BLK_TAMPON			: DISK_BLOC;							--| TAMPON POUR RECEVOIR LE BLOC ENTIER LU DU FICHIER
      subtype SOUS_BLOC		is UBYTE_ARRAY( 1 .. RESTE_A_ECRIRE );
      BLK_SRC_RELIQUAT		: SOUS_BLOC;			for BLK_SRC_RELIQUAT use at ADR_SRC;	--| MODELE DESTINATION
    begin
      BLOC_IO.READ( FDISK_A, BLK_TAMPON, POSITION );							--| LIRE LE BLOC DISQUE AU TAMPON
      BLK_TAMPON( 1 .. RESTE_A_ECRIRE ) := BLK_SRC_RELIQUAT( 1 .. RESTE_A_ECRIRE );				--| TRANSFERER LE NECESSAIRE
      BLOC_IO.WRITE( FDISK_A, BLK_TAMPON, POSITION );							--| ECRIRE LE BLOC DISQUE AU FICHIER
    end;
  end if;

end	FLOPPY_WRITE;
	--------------------------------------------------------------------------------------------------------------


--======================================================================================================================
end	FLOPPY_DRVR;