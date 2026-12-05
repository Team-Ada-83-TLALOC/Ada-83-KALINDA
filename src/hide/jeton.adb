--	JETON			LE JETON TOOLBOX (LOT 5A) : UNE TACHE GARDIENNE, DEMANDES SERVIES DANS L'ORDRE D'ARRIVEE

with KALINDA, MEMORY, GLOBALES;
use  KALINDA;

		package body		JETON			is

  task GARDIEN is
    entry DEMANDER;
    entry LIBERER;
  end GARDIEN;

  task body GARDIEN is											--| PRIS AU DEPART (PAR LE BUREAU) : D'ABORD LIBERER,
  begin													--| PUIS DEMANDER ET LIBERER TOUR A TOUR ; TERMINABLE
    loop												--| A L'ARRET DU SYSTEME
      select
        accept LIBERER;
      or
        terminate;
      end select;
      select
        accept DEMANDER;
      or
        terminate;
      end select;
    end loop;
  end GARDIEN;


  procedure PRENDRE ( T :KALINDA.NOYAU.TSK ) is
    use MEMORY;
  begin
    GARDIEN.DEMANDER;
    NOYAU.SET_CUR_TSK( T );
    if GLOBALES.GLOBS( NOYAU.GADR( T ) ).all.CUR_ZONE /= NO_ZONE then					--| LA ZONE OU IL ALLOUE
      SET_ZONE( GLOBALES.GLOBS( NOYAU.GADR( T ) ).all.CUR_ZONE );
    end if;
  end PRENDRE;


  procedure RENDRE is
  begin
    GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.CUR_ZONE := MEMORY.GET_ZONE;
    GARDIEN.LIBERER;
  end RENDRE;

end		JETON;
