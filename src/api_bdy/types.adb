with text_io;
use  text_io;

					-----
	package body			TYPES
					-----
is

  BITS_ADRESSE		: ADDRESS_WIDTH;								--| UTILE AUX CONVERSION D ADRESSE


			--===--
  function		 "AND"		( B :BYTE; U :UBYTE )	return BYTE
			--===--
  is
  begin return B and BYTE_OF( U );
  end	 "AND";
	--===--

			--==--
  function		 "OR"		( B :BYTE; U :UBYTE )	return BYTE
			--==--
  is
  begin return B or BYTE_OF( U );
  end	 "OR";
	--==--


			--==--
  function		 COPY		( NAME :STRING )		return FILNAM
			--==--
  is
    FNAM	: FILNAM;
  begin
    if NAME'LENGTH < FNAM.S'LENGTH then									--| LA CHAINE FOURNIE EST PLUS COURTE QUE L'ESPACE CHAINE COMPACTE
      FNAM.LEN := UBYTE( NAME'LENGTH );									--| METTRE LA LONGUEUR DE LA CHAINE FOURNIE DANS L'OCTET DE LONGUEUR DE LA CHAINE COMPACTE
    else												--| LA CHAINE FOURNIE EST TROP LONGUE
      FNAM.LEN := UBYTE( FNAM.S'LENGTH );									--| METTRE LA LONGUEUR MAXIMALE DE CHAINE COMPACTE (LA CHAINE FOURNIE SERA TRONQUEE
    end if;
    FNAM.S( 1..NATURAL( FNAM.LEN ) ) := NAME( NAME'FIRST..NAME'FIRST + NATURAL( FNAM.LEN ) -1 );			--| REPORTER LES CARACTERES SUIVANT LA LONGUEUR DETERMINEE AU DESSUS
    return FNAM;

  end	 COPY;
	--==--

												--| FAIT LA DIFFERENCE DE DEUX ADRESSES
			--========--
  function		DIFF_ADDRESS		( A1, A2 :SYSTEM.ADDRESS ) return INT
			--========--
  is
    D		: INT;
    function TO_INT is new UNCHECKED_CONVERSION( SYSTEM.ADDRESS, INT );

  begin

    begin
      D := TO_INT( A1 ) - TO_INT( A2 );
    exception
      when others => put_line( "INT siz" & integer'image( INT'size ) & "A1" & INT'image( TO_INT( A1 ) ) & "A2" & INT'image( TO_INT( A2 ) ) ); 
    end;

    return D;

  end	DIFF_ADDRESS;
	--========--
  pragma INLINE( DIFF_ADDRESS );



			--==========--												--| DECALE UNE ADRESSE
  function		OFFSET_ADDRESS		( A :SYSTEM.ADDRESS; OFFSET :INT ) return SYSTEM.ADDRESS
			--==========--
  is
    AOFS		: SYSTEM.ADDRESS;
    function TO_INT    is new UNCHECKED_CONVERSION ( SYSTEM.ADDRESS, INT );
    function TO_ADDRESS is new UNCHECKED_CONVERSION ( INT, SYSTEM.ADDRESS );
  begin
    AOFS := TO_ADDRESS ( TO_INT( A ) + OFFSET );
    return AOFS;

  end	OFFSET_ADDRESS;
	--==========--
  pragma INLINE( OFFSET_ADDRESS );


  procedure stop is begin null; end;	-- pour deverminage



begin
  if SYSTEM.ADDRESS'SIZE = 32 then
    BITS_ADRESSE := ARCH32;
  else
    BITS_ADRESSE := ARCH64;
  end if;

	-----
end	TYPES;
	-----