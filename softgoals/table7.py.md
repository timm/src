# table7.py

{% raw %}
```text
table7.py : paint the nfr7 report; rows in on stdin, table out.
Each d2h stage is ONE column, lo,mu (sd) -- lo cyan, mu yellow,
sd magenta -- so a stage reads as one triple, not three columns;
the counts stay plain, which is where the eye should not go.
Column widths are measured on the uncolored text, since column(1)
and friends count escape bytes as width. Colors are dropped when
stdout is not a tty (or NO_COLOR is set), so a redirect still
yields the plain table.
Usage: for m in models/*.py; do python3 nfr7.py $m; done | table7.py
```

```python
"""table7.py : paint the nfr7 report; rows in on stdin, table out.
Each d2h stage is ONE column, lo,mu (sd) -- lo cyan, mu yellow,
sd magenta -- so a stage reads as one triple, not three columns;
the counts stay plain, which is where the eye should not go.
Column widths are measured on the uncolored text, since column(1)
and friends count escape bytes as width. Colors are dropped when
stdout is not a tty (or NO_COLOR is set), so a redirect still
yields the plain table.
Usage: for m in models/*.py; do python3 nfr7.py $m; done | table7.py
"""
import sys, os

LO, MU, SD, OFF = "\033[36m", "\033[33m", "\033[35m", "\033[0m"
if not sys.stdout.isatty() or os.environ.get("NO_COLOR"):
  LO = MU = SD = OFF = ""

# name, letter, unit -- letters match REPORT_keys.md's A..O.
HEAD = (("model",  " ",       " "),    ("b4",    "A,B (C)", "%d2h"),
        ("all",    "D,E (F)", "%d2h"), ("keys",  "G,H (I)", "%d2h"),
        ("pool",   "J", "#"),          ("shared", "K", "#"),
        ("keys",   "L", "#"),          ("tries",  "M", "#"),
        ("%keys",  "N", "%"),          ("ms",     "O", "ms"))

def stage(lo, rest):
  "one d2h stage as (painted, plain); REST is 'mu (sd)', or '-'"
  mu, sd = (rest.split() + [""])[:2]
  return (f"{LO}{lo:>3}{OFF},{MU}{mu:>3}{OFF} {SD}{sd:>4}{OFF}",
          f"{lo:>3},{mu:>3} {sd:>4}")

def row(line):
  "one nfr7 line -> (painted cells, plain cells); junk passes through"
  r = line.rstrip().split(',')
  if len(r) != 13: return [line.rstrip()], [line.rstrip()]
  paint, plain = [r[0]], [r[0]]
  for i in (1, 3, 5):
    c, p = stage(r[i], r[i+1]); paint.append(c); plain.append(p)
  return paint + r[7:], plain + r[7:]

def table(lines):
  "print the rows under three header lines, aligned on plain widths"
  rows = [([h[1] for h in HEAD],) * 2, ([h[2] for h in HEAD],) * 2,
          ([h[0] for h in HEAD],) * 2] + [row(l) for l in lines if l.strip()]
  w = [max(len(p[i]) for _, p in rows if len(p) > i)
       for i in range(len(HEAD))]
  for paint, plain in rows:
    print("  ".join(c + " " * (w[i] - len(plain[i]))
                    for i, c in enumerate(paint)).rstrip())
  print(f"\nd2h x100: {LO}lo{OFF},{MU}mu{OFF} {SD}(sd){OFF}")

if __name__ == '__main__':
  table(sys.stdin)
```

{% endraw %}