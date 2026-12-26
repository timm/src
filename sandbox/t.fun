-- every rule; sigils inside strings must survive: := *t %t [x for y] {}
pat := "^%s*(.-)%s*$"
add := fn(t,x) { t[1+#t]=x; return x }
nest:= fn(x) { fn(y) { x+y } }
sq  := [x*x for x in %{3,1,2}]
ages:= [k|v*2 for k,v in *{tim=30, ann=20}]
lines = 0
for _ in ("a\nb\nc"):gmatch"[^\n]+" do lines = lines + 1 end

fn keys(t,    u) {
  u := [k for k,_ in *t]
  table.sort(u)
  return u }

fn sign(n) { if n < 0 { return -1 } elseif n == 0 { return 0 } else { return 1 } }
fn sum(t,    n) { n = 0; for x in %t { n = n + x }; return n }

print(pat)
print(add({}, 5), nest(40)(2))
print(sq[1], sq[2], sq[3])
print(ages.tim, ages.ann)
print(table.concat(keys{b=1,a=2}, ","), lines)
print(sign(-3), sign(0), sign(3), sum{1,2,3}, 2^4)
if true then return "done" end
