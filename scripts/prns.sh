#	IMPRIME LA PAGE DE CODE SOURCE DU FICHIER $1 (TRANCHE 1 DE 0 A 160 CARACTERES) AVEC ADDITION D UN FORM FEED AU PRAGMA PAGE;

enscript --filter="cat %s | sed '{s/pragma PAGE;/pragma PAGE;\f/}'" \
	 --margins=4:4:4:4 --truncate-lines \
	--header='-- vincent.morin@univ-brest.fr | $n le: $F a: $* | page $% / $=' \
	-T 10 -X ascii -f OxygenMono-Regular8 -F OxygenMono-Regular8 -p ./src_pdf/$2.pdf --slice=1 -O $1$2
