
with TEXT_IO, DIRECT_IO, ASM_CODE, TYPES;
use  TYPES;
--======================================================================================================================
												--| VERSION LINUX
	package body			FLOPPY_DRVR				is

--======================================================================================================================

  package BLOC_IO		is new DIRECT_IO( TYPES.DISK_BLOC );
  use BLOC_IO;

  type LECTEUR		is range 1 .. 2;								--| 1 : FLOPPY_A, 2 : FLOPPY_B
  FDISK			: array( LECTEUR ) of BLOC_IO.FILE_TYPE;					--| LE FICHIER LINUX DU DISQUE INSERE DANS CHAQUE LECTEUR
  FLOPPY_CAPACITY		: constant POSITIVE_COUNT	:= 100 * 1024 * 1024 / 512;

  DISK_INSERTED		: array( LECTEUR ) of BOOLEAN	:= ( others=> FALSE );

  type POLLFD		is record									--| INTERROGATION SANS ATTENTE DE L'ENTREE STANDARD (poll DE
				  FD		: INTEGER;					--| LINUX) : L'INVITE NE BLOQUE PLUS LA TACHE DANS GET_LINE, QUI
				  ATTENDUS	: SHORT_INTEGER;					--| EMPECHAIT L'ARRET DU SYSTEME TANT QU'UN LECTEUR ETAIT LIBRE
				  RENDUS	: SHORT_INTEGER;
				end record;
  for POLLFD use record
    FD		at 0 range 0 .. 31;
    ATTENDUS	at 4 range 0 .. 15;
    RENDUS	at 6 range 0 .. 15;
  end record;

  function NUMERO ( P :PERIPHERAL ) return LECTEUR is							--| LE LECTEUR D'UN PERIPHERIQUE
  begin
    if P = FLOPPY_B then return 2; end if;
    return 1;
  end NUMERO;

  function POLL ( FDS :ADDRESS; NFDS :LONG_INTEGER; TIMEOUT :INTEGER ) return INTEGER;
  pragma INTERFACE( C, POLL );

  function ENTREE_PRETE return BOOLEAN is								--| UNE LIGNE (OU LA FIN) ATTEND SUR L'ENTREE STANDARD
    P		: POLLFD	:= ( FD => 0, ATTENDUS => 1, RENDUS => 0 );					--| POLLIN
  begin
    return POLL( P'ADDRESS, 1, 0 ) > 0;
  end ENTREE_PRETE;

  task DETECTE_INSERTION_EJECTION;
  task body DETECTE_INSERTION_EJECTION is
    use TEXT_IO, EVENTS;
    COMMANDE	: STRING( 1 .. 64 );
    L_LUE		: NATURAL;
    I_DEB, I_FIN	: NATURAL;
    INVITE	: BOOLEAN	:= FALSE;									--| L'INVITE EST AFFICHEE
    FIN_ENTREE	: BOOLEAN	:= FALSE;									--| L'ENTREE STANDARD EST FERMEE : PLUS D'INSERTION
  begin
    loop
      if ( not DISK_INSERTED( 1 ) or not DISK_INSERTED( 2 ) ) and not FIN_ENTREE then				--| UN LECTEUR AU MOINS EST LIBRE : "I NOM" INSERE LE FICHIER
        if not INVITE then										--| NOM DANS LE PREMIER LECTEUR LIBRE ; L'EVENEMENT DISQUE PORTE
          PUT( "DISK (I(nsert) nom > " );								--| LE NUMERO DU LECTEUR, COMME SUR LE MACINTOSH
          INVITE := TRUE;
        end if;
        if ENTREE_PRETE then										--| LIRE SEULEMENT SI UNE LIGNE ATTEND
          INVITE := FALSE;
          begin
            GET_LINE( COMMANDE, L_LUE );
          exception
            when TEXT_IO.END_ERROR => FIN_ENTREE := TRUE; L_LUE := 0;
          end;
          if L_LUE > 1 and then ( COMMANDE( 1 ) = 'i' or COMMANDE( 1 ) = 'I' ) then
            I_DEB := 2;     while I_DEB < L_LUE and then COMMANDE( I_DEB ) = ' ' loop I_DEB := I_DEB + 1; end loop;
            I_FIN := I_DEB; while I_FIN < L_LUE and then COMMANDE( I_FIN ) /= ' ' loop I_FIN := I_FIN + 1; end loop;
            declare
              D	: LECTEUR	:= 1;
            begin
              if DISK_INSERTED( 1 ) then D := 2; end if;
              begin
                BLOC_IO.OPEN( FDISK( D ), INOUT_FILE, COMMANDE( I_DEB .. I_FIN ) );
              exception
                when BLOC_IO.NAME_ERROR =>
                  BLOC_IO.CREATE( FDISK( D ), INOUT_FILE, COMMANDE( I_DEB .. I_FIN ) );
                  BLOC_IO.WRITE( FDISK( D ), (others=>16#FF#), FLOPPY_CAPACITY );				--| ALLONGER LE FICHIER A SA TAILLE
              end;
              DISK_INSERTED( D ) := TRUE;
              EVENTS.POST_EVENT( DISK_EVENT, LONG( D ), null );
            end;
          end if;
        end if;
      end if;
      exit when not ASM_CODE.INTERRUPTIONS_ON and ASM_CODE.HALTED;
      delay( 0.2 );											--| ATTENTE COURTE : L'ENTREE EST INTERROGEE SANS BLOQUER
    end loop;
    for D in LECTEUR loop
      if BLOC_IO.IS_OPEN( FDISK( D ) ) then BLOC_IO.CLOSE( FDISK( D ) ); end if;
    end loop;
  end DETECTE_INSERTION_EJECTION;

					-----------
	procedure				FLOPPY_OPEN			( PIL :DRIVER )

is
  FLGS		: DRVR_FLAGS	:= DEVICES.GET_FLAGS( PIL );						--| LIRE LES INDICATEURS DU PILOTE
begin
  FLGS( OPEN ) := TRUE;										--| INDIQUER L'OUVERTURE
  SET_FLAGS( OF_DRIVER => PIL, FLAGS=> FLGS );								--| REMETTRE LES INDICATEURS MODIFIES
  FLOPPY_A := NEW_PERIPHERAL( PIL );									--| UN PERIPHERIQUE PAR LECTEUR POUR LE MEME PILOTE
  SET_NAME( FLOPPY_A, "FLOPPY_A" );
  FLOPPY_B := NEW_PERIPHERAL( PIL );
  SET_NAME( FLOPPY_B, "FLOPPY_B" );

end	FLOPPY_OPEN;
	--------------------------------------------------------------------------------------------------------------


					------------
	procedure				FLOPPY_CLOSE			( PIL :DRIVER )

is
  FLGS		: DRVR_FLAGS	:= DEVICES.GET_FLAGS( PIL );						--| LIRE LES INDICATEURS DU PILOTE
begin
  FLGS( OPEN ) := FALSE;										--| INDIQUER LA FERMETURE
  SET_FLAGS( OF_DRIVER =>PIL, FLAGS =>FLGS );								--| REMETTRE LES INDICATEURS MODIFIES

  for D in LECTEUR loop
    if BLOC_IO.IS_OPEN( FDISK( D ) ) then BLOC_IO.CLOSE( FDISK( D ) ); end if;
  end loop;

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
  if CMD = CMD_EJECT then										--| EJECTION : LE FICHIER DU DISQUE EST FERME ET LE LECTEUR
    declare											--| LIBERE ; L'INVITE "DISK (I(nsert) nom >" REVIENT
      D	: constant LECTEUR	:= NUMERO( P );
    begin
      if DISK_INSERTED( D ) then
        BLOC_IO.CLOSE( FDISK( D ) );
        DISK_INSERTED( D ) := FALSE;
      end if;
    end;
  end if;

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
      BLOC_IO.READ( FDISK( NUMERO( P ) ), BLK_DST, POSITION );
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
      BLOC_IO.READ( FDISK( NUMERO( P ) ), BLK_TAMPON, POSITION );						--| LIRE LE BLOC DISQUE AU TAMPON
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
      BLOC_IO.WRITE( FDISK( NUMERO( P ) ), BLK_SRC, POSITION );						--| ECRIRE LE BLOC DISQUE AU FICHIER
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
      BLOC_IO.READ( FDISK( NUMERO( P ) ), BLK_TAMPON, POSITION );						--| LIRE LE BLOC DISQUE AU TAMPON
      BLK_TAMPON( 1 .. RESTE_A_ECRIRE ) := BLK_SRC_RELIQUAT( 1 .. RESTE_A_ECRIRE );				--| TRANSFERER LE NECESSAIRE
      BLOC_IO.WRITE( FDISK( NUMERO( P ) ), BLK_TAMPON, POSITION );						--| ECRIRE LE BLOC DISQUE AU FICHIER
    end;
  end if;

end	FLOPPY_WRITE;
	--------------------------------------------------------------------------------------------------------------


--======================================================================================================================
end	FLOPPY_DRVR;