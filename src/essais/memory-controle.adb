--        MEMORY.CONTROLE               CORPS

with UNCHECKED_CONVERSION;

          package body	MEMORY.CONTROLE	is

  function  EN_A_BP_HDR	  is new UNCHECKED_CONVERSION( ADDRESS, A_BP_HDR );
  function  EN_ADRESSE	  is new UNCHECKED_CONVERSION( A_BP_HDR, ADDRESS );

  HB			  : constant LONG		  := BP_HDR'SIZE / STORAGE_UNIT;


  function  OCTETS_PAR_ENTETE	  return LONG is
  begin
    return HB;
  end OCTETS_PAR_ENTETE;


  function  IMG		  ( N :LONG ) return STRING is
    S			  : constant STRING		  := LONG'IMAGE( N );
  begin
    return S( S'FIRST + 1 .. S'LAST );
  end IMG;


  function  LIBRE_REEL	  ( Z :ZONE ) return SBYTES is
    I			  : IHDR			  := 1;
    S			  : SBYTES		  := 0;
  begin
    while I < Z.all.EZ.ILIMIT loop
      if Z.all.CZ( I ).TYP = FREE_BLK then
        S := S + SBYTES( Z.all.CZ( I ).PHY_HSIZE ) * SBYTES( HB );
      end if;
      I := I + IHDR( Z.all.CZ( I ).PHY_HSIZE );
    end loop;
    return S;
  end LIBRE_REEL;


  function  IMAGE_ZONE	  ( Z :ZONE ) return STRING is
    function SUITE ( I :IHDR; N :NATURAL ) return STRING is
      B			  : BP_HDR		  renames Z.all.CZ( I );
      function T return STRING is
      begin
        case B.TYP is
          when FREE_BLK  => return "L";
          when FIX_BLK   => return "F";
          when REL_BLK   =>
            if B.H_NEXT_FREE /= null and then B.H_NEXT_FREE.all.ATTRS( LOCKED ) then return "V"; end if;
            if B.H_NEXT_FREE /= null and then B.H_NEXT_FREE.all.ATTRS( PURGEABLE ) then return "P"; end if;
            return "R";
          when others    => return "?";
        end case;
      end T;
    begin
      if I >= Z.all.EZ.ILIMIT or N > 400 then
        return "|" & IMG( LONG( I ) );
      end if;
      if B.PHY_HSIZE <= 0 then
        return " " & IMG( LONG( I ) ) & T & "0!";
      end if;
      return " " & IMG( LONG( I ) ) & T & IMG( LONG( B.PHY_HSIZE ) ) & SUITE( I + IHDR( B.PHY_HSIZE ), N + 1 );
    end SUITE;
  begin
    return "IALLOC=" & IMG( LONG( Z.all.EZ.IALLOC ) ) & SUITE( 1, 0 );
  end IMAGE_ZONE;


  function  VERIFIE		  ( Z :ZONE; NB_POIGNEES :LONG := -1 ) return STRING is
    I			  : IHDR			  := 1;
    IALLOC_VU		  : BOOLEAN		  := Z.all.EZ.IALLOC = 0 or Z.all.EZ.IALLOC = Z.all.EZ.ILIMIT;
    LIBRE			  : SBYTES		  := 0;
    MAITRES, MAITRES_LIBRES	  : LONG			  := 0;
    H			  : A_BP_HDR;
  begin
    if Z.all.EZ.ILIMIT < 2 or Z.all.EZ.ILIMIT > Z.all.LAST then
      return "ILIMIT HORS ZONE";
    end if;
    if Z.all.CZ( Z.all.EZ.ILIMIT ).TYP /= FIX_BLK or Z.all.CZ( Z.all.EZ.ILIMIT ).Z /= Z then
      return "BLOC DE FIN ABIME";
    end if;

    while I < Z.all.EZ.ILIMIT loop									--| LES BLOCS, DE PROCHE EN PROCHE
      declare
        B			  : BP_HDR		  renames Z.all.CZ( I );
        T			  : constant LONG		  := LONG( B.PHY_HSIZE );
        LIEU		  : constant STRING		  := " EN " & IMG( LONG( I ) );
      begin
        if I = Z.all.EZ.IALLOC then IALLOC_VU := TRUE; end if;
        if T <= 0 or else LONG( I ) + T > LONG( Z.all.EZ.ILIMIT ) then
          return "TAILLE" & LONG'IMAGE( T ) & LIEU;
        end if;
        case B.TYP is
          when FREE_BLK =>
            LIBRE := LIBRE + SBYTES( T ) * SBYTES( HB );
          when FIX_BLK =>
            if B.Z /= Z then return "FIXE SANS SA ZONE" & LIEU; end if;
            if LONG( B.ESPACE_VIDE ) >= HB then return "VIDE FIXE" & LIEU; end if;
            declare											--| UN BLOC DE MAITRES ?
              TOUS		    : BOOLEAN		  := T - 1 = Z.all.EZ.QUOTA;				--| UN BLOC DE QUOTA MAITRES (MORE_MASTERS)
              N, NL		    : LONG		  := 0;
            begin
              for J in I + 1 .. I + IHDR( T - 1 ) loop
                if not Z.all.CZ( J ).TYP'VALID or else Z.all.CZ( J ).PHY_HSIZE /= 1 then TOUS := FALSE; exit; end if;
                case Z.all.CZ( J ).TYP is
                  when MAST	   => N  := N + 1;
                  when FREE_MAST => NL := NL + 1;
                  when others	   => TOUS := FALSE;
                end case;
                exit when not TOUS;
              end loop;
              if TOUS then
                MAITRES := MAITRES + N; MAITRES_LIBRES := MAITRES_LIBRES + NL;
                for J in I + 1 .. I + IHDR( T - 1 ) loop
                  declare
                    M	    : BP_HDR		  renames Z.all.CZ( J );
                  begin
                    if M.TYP = MAST then
                      if M.Z /= Z then return "MAITRE SANS SA ZONE EN " & IMG( LONG( J ) ); end if;
                      if M.ADATA /= NULL_ADDRESS and not M.ATTRS( INROM ) then
                        H := EN_A_BP_HDR( OFFSET_ADDRESS( M.ADATA, -INT( HB ) ) );
                        if H.all.TYP /= REL_BLK or else EN_ADRESSE( H.all.H_NEXT_FREE ) /= Z.all.CZ( J )'ADDRESS then
                          return "MAITRE EN " & IMG( LONG( J ) ) & " VERS UN BLOC QUI N'EST PAS LE SIEN";
                        end if;
                      end if;
                    end if;
                  end;
                end loop;
              end if;
            end;
          when REL_BLK =>
            if B.Z /= Z then return "RELOGEABLE SANS SA ZONE" & LIEU; end if;
            if LONG( B.ESPACE_VIDE ) >= HB then return "VIDE RELOGEABLE" & LIEU; end if;
            H := B.H_NEXT_FREE;
            if H = null then return "RELOGEABLE SANS MAITRE" & LIEU; end if;
            if H.all.TYP /= MAST then return "MAITRE NON ALLOUE" & LIEU; end if;
            if H.all.ADATA /= Z.all.CZ( I + 1 )'ADDRESS then return "MAITRE NE POINTE PAS SUR SON BLOC" & LIEU; end if;
            if H.all.Z /= Z then return "MAITRE D'UNE AUTRE ZONE" & LIEU; end if;
          when others =>
            return "TYPE MAITRE AU NIVEAU DES BLOCS" & LIEU;
        end case;
        I := I + IHDR( T );
      end;
    end loop;
    if I /= Z.all.EZ.ILIMIT then return "CHAINE DES BLOCS NE FINIT PAS SUR ILIMIT"; end if;
    if not IALLOC_VU then return "IALLOC" & IHDR'IMAGE( Z.all.EZ.IALLOC ) & " N'EST PAS UNE FRONTIERE DE BLOC"; end if;

    declare											--| LA LISTE DES MAITRES LIBRES
      N			  : LONG			  := 0;
    begin
      H := Z.all.EZ.H_LIBRE;
      while H /= null loop
        if H.all.TYP /= FREE_MAST then return "MAITRE LIBRE MAL MARQUE"; end if;
        N := N + 1;
        if N > 1_000_000 then return "LISTE DES MAITRES LIBRES EN BOUCLE"; end if;
        H := H.all.H_NEXT_FREE;
      end loop;
      if N /= MAITRES_LIBRES then
        return "MAITRES LIBRES : LISTE" & LONG'IMAGE( N ) & " /= BLOCS" & LONG'IMAGE( MAITRES_LIBRES );
      end if;
    end;
    if MAITRES /= Z.all.EZ.CHDLS then
      return "CHDLS" & LONG'IMAGE( Z.all.EZ.CHDLS ) & " /= MAITRES" & LONG'IMAGE( MAITRES );
    end if;
    if NB_POIGNEES >= 0 and MAITRES /= NB_POIGNEES then
      return "POIGNEES" & LONG'IMAGE( MAITRES ) & " /= ATTENDUES" & LONG'IMAGE( NB_POIGNEES );
    end if;
    if LIBRE /= Z.all.EZ.CBFREE then
      return "CBFREE" & SBYTES'IMAGE( Z.all.EZ.CBFREE ) & " /= LIBRE REEL" & SBYTES'IMAGE( LIBRE );
    end if;
    return "";
  end VERIFIE;

end	MEMORY.CONTROLE;
