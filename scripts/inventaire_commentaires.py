#!/usr/bin/env python3
"""INVENTAIRE_COMMENTAIRES.PY  usage : scripts/inventaire_commentaires.py [repertoire]   (defaut : src)

Inventaire du code Ada mis en commentaire dans KALINDA.

Une ligne est consideree comme du code commente si elle commence par `--`
(mais pas `--|`, qui est le commentaire descriptif de l'auteur) et que le
reste ressemble a de l'Ada : point-virgule final, affectation, mot-cle.
Les lignes consecutives sont regroupees en blocs.
"""
import re, sys, os, json

CODE = re.compile(r"(;\s*(--.*)?$)|(:=)|^\s*(begin|end|if|elsif|else|loop|declare|exception|when|for|while|case|return|procedure|function|package|with|use|pragma|null|exit|raise|select|accept|delay)\b", re.I)

def scan(path):
	blocs, cur = [], None
	with open(path, encoding="latin-1") as f:
		for n, line in enumerate(f, 1):
			s = line.expandtabs(10).strip()
			ok = False
			if s.startswith("--") and not s.startswith("--|"):
				body = s[2:].strip()
				if body and not set(body) <= set("-=_#.* ") and CODE.search(body):
					ok = True
			if ok:
				if cur and cur[1] == n - 1:
					cur[1] = n; cur[2] += 1
				else:
					cur = [n, n, 1]; blocs.append(cur)
	return blocs

root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")
res = {}
for d, _, fs in os.walk(root):
	for fn in fs:
		if fn.endswith((".adb", ".ads")):
			p = os.path.join(d, fn)
			b = scan(p)
			if b:
				res[os.path.relpath(p, root)] = b
tot = sorted(res.items(), key=lambda kv: -sum(x[2] for x in kv[1]))
for p, b in tot:
	n = sum(x[2] for x in b)
	gros = [f"{x[0]}-{x[1]}" for x in b if x[2] >= 5]
	print(f"{n:5d} lignes  {len(b):3d} blocs  {p:50s} gros blocs: {' '.join(gros)}")
print("TOTAL", sum(sum(x[2] for x in b) for b in res.values()))
