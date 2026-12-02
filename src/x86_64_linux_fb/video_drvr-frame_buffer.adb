with SYSTEM, UNCHECKED_CONVERSION, TYPES;
with TEXT_IO; use TEXT_IO;
--|-------------------------------------------------------------------------------------------------
--|		PACKAGE BODY FRAME_BUFFER	(VERSION POUR LINUX CONSOLE)
--|-------------------------------------------------------------------------------------------------
separate ( VIDEO_DRVR )
package body FRAME_BUFFER is

  type FB_FIX_SCREENINFO	is record
			ID		: STRING(1..16);
			MEMSTART		: SYSTEM.ADDRESS;
			MEMLEN		: LONG;
			FBTYPE, AUXTYPE	: LONG;
			FBVISUAL		: LONG;
			XPANSTEP, YPANSTEP	: SHORT;
			YWRAPSTEP		: SHORT;
			LINELEN		: LONG;
			MMIOSTART		: SYSTEM.ADDRESS;
			MMIOLEN		: LONG;
			ACCEL		: LONG;
			RSRV1,RSRV2,RSRV3	: SHORT;
			end record;
  FINFO			: FB_FIX_SCREENINFO;

  type FB_BITFIELD		is record
			OFFSET, LENGTH, MSB_RIGHT	: LONG; 
			end record;
	
  type FB_VAR_SCREENINFO	is record
			XRES			:LONG;
			YRES			:LONG;
			XRES_VIRTUAL		:LONG;
			YRES_VIRTUAL		:LONG;
			XOFFSET, YOFFSET		:LONG;
			BPERPIXEL			:LONG;
			GRAYSCALE			:LONG;
			R, G, B, T		:FB_BITFIELD;
			NONSTD			:LONG;
			ACTIVATE			:LONG;
			HEIGHT			:LONG;
			WIDTH			:LONG;
			ACCEL			:LONG;
			PIXCLK			:LONG;
			LEFT_MARG, RIGH_MARG	:LONG;
			UPP_MARG, LOW_MARG		:LONG;
			H_SYNC, V_SYNC		:LONG;
			SYNC			:LONG;
			VMODE			:LONG;
			ROTATE			:LONG;
			RSRV1,RSRV2,RSRV3,RSRV4,RSRV5	:LONG;
			end record;
  VINFO			: FB_VAR_SCREENINFO;
  
  DEV	: constant STRING	:= "/dev/fb0" & ASCII.NUL;
  DEVREF	: LONG;

  function  OPEN   ( NAME :SYSTEM.ADDRESS; CMD :LONG )				return LONG;
  procedure IOCTL  ( FD :LONG; CMD :INTEGER; ARG :SYSTEM.ADDRESS );
  function  MMAP   ( ASTART :LONG; LENGTH :LONG; PROT, FLAGS, FD, OFFSET :LONG )	return SYSTEM.ADDRESS;
  procedure MUNMAP ( A :SYSTEM.ADDRESS; SIZE :LONG );
  procedure CLOSE  ( FD :LONG );
  function  ERROR			return LONG;

  pragma IMPORT (C, OPEN, "open");
  pragma IMPORT (C, IOCTL, "ioctl");
  pragma IMPORT (C, MMAP, "mmap");  
  pragma IMPORT (C, MUNMAP, "munmap");
  pragma IMPORT (C, CLOSE, "close");
  pragma IMPORT (C, ERROR, "__get_errno");

  BUFFER_START, BUFFER_END,
  LINE_START,   PIX_ADR	: SYSTEM.ADDRESS;
  PIX_SIZ,      ROWBYTES	: LONG;

  H_OFFSET	: NATURAL_SHORT	:= 1920 - 640;
  V_REDUC		: NATURAL_SHORT	:= 1080 - 480;

--______________________________________________________________________________________________________________________


--______________________________________________________________________________________________________________________

  	procedure			MOVETO			( V, H :NATURAL_SHORT ) is

  begin
    LINE_START := OFFSET_ADDRESS( BUFFER_START , INT( V ) * INT( ROWBYTES ) + INT( H + H_OFFSET ) * INT( PIX_SIZ ) );
    PIX_ADR := LINE_START;

  end	MOVETO;


--______________________________________________________________________________________________________________________

  	procedure			PIX_NOIR			is

    PIXEL		: LONG;		for PIXEL'ADDRESS use PIX_ADR;					--| LE PIXEL A NOIRCIR  EST A L'ADRESSE DU POINTEUR
  begin
    PIXEL := 0;											--| AFFECTER NOIR
    PIX_ADR := OFFSET_ADDRESS( PIX_ADR , INT( PIX_SIZ ) );							--| PUIS DEPLACER LE POINTEUR D'UN PIXEL

  end	PIX_NOIR;


--______________________________________________________________________________________________________________________

	procedure			PIX_BLANC			is

    PIXEL		: LONG;		for PIXEL'ADDRESS use PIX_ADR;					--| LE PIXEL A NOIRCIR  EST A L'ADRESSE DU POINTEUR				--|
  begin
    PIXEL := 16#00FFFFFF#;										--| AFFECTER BLANC
    PIX_ADR := OFFSET_ADDRESS( PIX_ADR , INT( PIX_SIZ ) );							--| PUIS DEPLACER LE POINTEUR D'UN PIXEL

  end	PIX_BLANC;


--______________________________________________________________________________________________________________________

 	procedure			INC_X			is

  begin
    PIX_ADR := OFFSET_ADDRESS ( PIX_ADR , INT( PIX_SIZ ) );							--| DEPLACER LE POINTEUR D'UN PIXEL

  end	INC_X;


--______________________________________________________________________________________________________________________

	procedure			INC_Y			is

    DESTINATION	: SYSTEM.ADDRESS	:= OFFSET_ADDRESS( LINE_START , INT( ROWBYTES ) );			--| AJOUTER UNE RANGEE AU DEBUT DE LIGNE DU MOVETO PRECEDENT
  begin
    PIX_ADR    := DESTINATION;									--| DEBUT DE NOUVELLE LIGNE
    LINE_START := DESTINATION;									--| METTRE A JOUR POUR LA PROCHAINE DESCENTE

  end	INC_Y;


--______________________________________________________________________________________________________________________

	function			PIX_PEEK			return BOOLEAN is				--| RETOURNE VRAI SI LE PIXEL EST NOIR (ENCRE) N AVANCE PAS AU SUIVANT

    PIXEL		: LONG;		for PIXEL'ADDRESS use PIX_ADR;					--| LE PIXEL A TESTER  EST A L'ADRESSE DU POINTEUR				--|
  begin
    return not (PIXEL = 16#00FF_FFFF#);									--| VRAI (ENCRE) SI PAS TOTALEMENT BLANC 

  end	PIX_PEEK;


--______________________________________________________________________________________________________________________

	function			PIX_READ			return BOOLEAN is				--| RETOURNE VRAI SI LE PIXEL EST NOIR (ENCRE) ET AVANCE AU SUIVANT

    PIXEL		: LONG;		for PIXEL'ADDRESS use PIX_ADR;					--| LE PIXEL A LIRE  EST A L'ADRESSE DU POINTEUR				--|
    VAL_PIX	: LONG		:= PIXEL;								--| PRENDRE LA VALEUR DU PIXEL
  begin
    PIX_ADR := OFFSET_ADDRESS( PIX_ADR , INT( PIX_SIZ ) );							--| DEPLACER LE POINTEUR D'UN PIXEL (ON A GARE LA VALEUR DU PIXEL)
    return not (VAL_PIX = 16#00FF_FFFF#);								--| VRAI (ENCRE) SI PAS TOTALEMENT BLANC 
  end;

		-------------
  procedure	OP_OK_REFRESH
  is		-------------
  begin null;
  end	OP_OK_REFRESH;
	-------------


begin
  DEVREF := OPEN ( DEV'ADDRESS, 2 );				PUT_LINE ( "erropen" & long'image(error) );
  IOCTL( DEVREF, 16#4602#, FINFO'ADDRESS );			PUT_LINE ( "errioctl_1" & long'image(error) );
  IOCTL( DEVREF, 16#4600#, VINFO'ADDRESS );			PUT_LINE ( "errioctl_2" & long'image(error) );
  BUFFER_START := MMAP ( 0, FINFO.MEMLEN, 3, 1, DEVREF, 0 );	PUT_LINE ( "errioctl_3" & long'image(error) );

  BUFFER_END      := OFFSET_ADDRESS( BUFFER_START , INT( FINFO.MEMLEN ) );
  PIX_ADR         := BUFFER_START;
--  SCREEN_WIDTH    := SHORT( VINFO.XRES ) - SHORT( H_OFFSET );
--  SCREEN_HEIGHT   := SHORT( VINFO.YRES ) - SHORT( V_REDUC );
  PIX_SIZ         := VINFO.BPERPIXEL / 8;
  ROWBYTES        := VINFO.XRES * PIX_SIZ;

  PUT_LINE ( "frame_buffer : width " & long'image(VINFO.XRES)
	 & " height" & long'image(VINFO.YRES)
	 & " row" & long'image(rowbytes) );


--======================================================================================================================
end	FRAME_BUFFER;
