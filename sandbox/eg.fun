-- eg.fun : columns that summarize themselves. Run: lua fun.lua eg.fun
-- Shows: fn, :=, { } blocks, implicit return, in *t, in %t, [list], [k|v].
fmt := string.format

-- one line, one expression: no "return" needed
fn Num(txt) { {txt=txt, n=0, mu=0, m2=0} }
fn Sym(txt) { {txt=txt, n=0, has={}} }
fn col(txt) { (txt:find"^[A-Z]" and Num or Sym)(txt) } -- "Age" is a Num

fn add(i,v) {
  i.n = i.n + 1
  if i.has { i.has[v] = 1 + (i.has[v] or 0) } else {
    d := v - i.mu
    i.mu = i.mu + d/i.n
    i.m2 = i.m2 + d*(v - i.mu) }
  return v }

fn mid(i) {
  if not i.has { return i.mu }
  most,mode := -1
  for k,n in *i.has { if n > most { most,mode = n,k } }
  return mode }

fn sd(i)   { (i.has or i.n < 2) and 0 or (i.m2/(i.n - 1))^.5 }
fn show(i) { fmt("%-6s n %s mid %-5s sd %.2f", i.txt, i.n, mid(i), sd(i)) }

names := {"name", "Age", "Shoes", "job"}
rows  := {{"tim", 30, 10, "prof"}, {"ann", 20,  7, "dev"},
          {"bob", 45, 11, "dev"},  {"cat", 35,  8, "dev"}}

cols := [col(s) for s in %names]                 -- a list
for row in %rows { for c,v in %row { add(cols[c], v) } }
for c in %cols { print(show(c)) }

mids := [c.txt|mid(c) for c in %cols]            -- a dict
table.sort(rows, fn(a,b) { a[2] < b[2] })        -- an anonymous function
young := [r[1] for r in %rows]
print(fmt("mid Age %s; youngest first: %s", mids.Age,
          table.concat(young, " ")))
if mids.job == "dev" then print("old style blocks still work") end
