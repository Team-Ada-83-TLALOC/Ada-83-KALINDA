#	IMPRIME LA PAGE DE COMMENTAIRES DU FICHIER $1 (TRANCHE 2 COMMENCANT A 161 CARACTERES)

enscript --margins=:10:: --header='le: $F a: $* |----- commentaires : $n -----|page $% / $=' -T 20 -X ascii -f ascii-bold5 -F ascii-bold5 -L 150 -d RICOH_SP_112SU_DDST --slice=2 -O $1
