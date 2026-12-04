with TEXT_IO, UNCHECKED_CONVERSION;
--======================================================================================================================
										--| VERSION LINUX
	package body		CHARGEUR_HOTE		is

--======================================================================================================================

  type MOT			is range -2**63 .. 2**63 - 1;
  function VALEUR		is new UNCHECKED_CONVERSION( SYSTEM.ADDRESS, MOT );

  RTLD_NOW			: constant INTEGER	:= 2;

  function DLOPEN ( FICHIER :SYSTEM.ADDRESS; MODE :INTEGER ) return SYSTEM.ADDRESS;
  pragma INTERFACE( C, DLOPEN );
  function DLSYM ( BIBLIOTHEQUE :SYSTEM.ADDRESS; SYMBOLE :SYSTEM.ADDRESS ) return SYSTEM.ADDRESS;
  pragma INTERFACE( C, DLSYM );
  function DLERROR return SYSTEM.ADDRESS;
  pragma INTERFACE( C, DLERROR );
  function DLCLOSE ( BIBLIOTHEQUE :SYSTEM.ADDRESS ) return INTEGER;
  pragma INTERFACE( C, DLCLOSE );


  function NULLE ( A :SYSTEM.ADDRESS ) return BOOLEAN is
  begin
    return VALEUR( A ) = 0;
  end NULLE;


  procedure ECHEC ( QUOI :STRING ) is							--| RAISON DONNEE PAR dlerror DANS LA CONSOLE
    A				: constant SYSTEM.ADDRESS := DLERROR;
  begin
    if NULLE( A ) then
      TEXT_IO.PUT_LINE( "CHARGEUR_HOTE : " & QUOI );
    else
      declare
        C			: STRING( 1 .. 200 );					for C use at A;
        L			: NATURAL		:= 0;
      begin
        while L < C'LAST and then C( L + 1 ) /= ASCII.NUL loop
          L := L + 1;
        end loop;
        TEXT_IO.PUT_LINE( "CHARGEUR_HOTE : " & QUOI & " : " & C( 1 .. L ) );
      end;
    end if;
    raise CHARGEMENT_IMPOSSIBLE;
  end ECHEC;


  function CHARGE ( CHEMIN :STRING; NOM :STRING; BASE_TOC :SYSTEM.ADDRESS ) return POINTS_D_ENTREE is
    C_CHEMIN			: constant STRING	:= CHEMIN & ASCII.NUL;
    BIBLIOTHEQUE		: SYSTEM.ADDRESS;
    E				: POINTS_D_ENTREE;

    function SYMBOLE ( S :STRING ) return SYSTEM.ADDRESS is				--| CONVENTIONS DE NOMMAGE DE GNAT
      C_S			: constant STRING	:= S & ASCII.NUL;
      A				: constant SYSTEM.ADDRESS := DLSYM( BIBLIOTHEQUE, C_S'ADDRESS );
    begin
      if NULLE( A ) then
        ECHEC( "symbole " & S & " absent de " & CHEMIN );
      end if;
      return A;
    end SYMBOLE;

  begin
    BIBLIOTHEQUE := DLOPEN( C_CHEMIN'ADDRESS, RTLD_NOW );
    if NULLE( BIBLIOTHEQUE ) then
      ECHEC( "ouverture de " & CHEMIN );
    end if;
    declare
      BASE			: SYSTEM.ADDRESS;				for BASE use at SYMBOLE( "dispatch__base_toc" );
    begin
      BASE := BASE_TOC;									--| AVANT L'ELABORATION DE L'APPLICATION
    end;
    E.INIT      := SYMBOLE( NOM & "init" );						--| gnatbind -n -LNOM
    E.PRINCIPAL := SYMBOLE( "_ada_" & NOM );						--| PROGRAMME PRINCIPAL DE BIBLIOTHEQUE
    E.FINAL     := SYMBOLE( NOM & "final" );
    E.BIBLIOTHEQUE := BIBLIOTHEQUE;
    return E;
  end CHARGE;


  procedure DECHARGE ( E :POINTS_D_ENTREE ) is
  begin
    if DLCLOSE( E.BIBLIOTHEQUE ) /= 0 then
      TEXT_IO.PUT_LINE( "CHARGEUR_HOTE : dlclose a echoue" );
    end if;
  end DECHARGE;

--======================================================================================================================
end	CHARGEUR_HOTE;
