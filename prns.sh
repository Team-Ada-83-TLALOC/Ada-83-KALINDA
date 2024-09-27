#	IMPRIME LA PAGE DE CODE SOURCE DU FICHIER $1 (TRANCHE 1 DE 0 A 160 CARACTERES) AVEC ADDITION D UN FORM FEED AU PRAGMA PAGE;

enscript --filter="cat %s | sed '{s/--|/                                                    /;s/pragma PAGE;/pragma PAGE;\f/}'" \
	 --margins=15::: --line-numbers --truncate-lines \
	--header='le: $F a: $* |----- code source : $n -----|page $% / $=' \
	-T 10 -X ascii -f ascii-bold6 -F ascii-bold6 -p ./src_pdf/$2.pdf --slice=1 -O $1$2
