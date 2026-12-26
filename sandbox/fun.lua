#!/usr/bin/env lua
-- fun.lua : tiny lua dialect -> lua, all regex, line counts kept.
--   lua fun.lua fred.fun jane.lua   run fred.fun (the dialect); then jane.lua (Lua)
--   require"aa.fun"                 in either kind of file: load aa.fun (the dialect)
--   require"fun"                    in Lua: teaches require about .fun files
--   fn -> function           x,y := a,b -> local x,y = a,b
--   in *t  -> in pairs(t)    [e for v in it]     -> list
--   in %t  -> in ipairs(t)   [k|v for k,v in it] -> dict
--   in f() -> verbatim       strings/comments untouched
-- Blocks may be braces (then, do and end still work):
--   fn f(a) { body }        -> function f(a) body end
--   if x { a } else { b }   -> if x then a else b end       (and elseif)
--   for x in %t { body }    -> for _,x in ipairs(t) do body end (and while)
-- A function whose body is one line holding one bare expression returns it:
--   fn(a) { a+1 }           -> function(a) return a+1 end
-- In the header of a brace block, a table must not follow a space: f{1}, ({1}).
local hid,hide,STMT,ret,blocks,block,comp,fun

function hide(x) hid[1+#hid]=x; return "\1"..#hid.."\1" end

STMT = " return if for while local do repeat break goto "
function ret(b,    flat) -- "return ", if b is one line, one bare expression
  flat = b:gsub("%b()",""):gsub("%b{}",""):gsub("%b[]","")
  return (flat:find"[;\n]" or flat:find"[^=<>~]=[^=]" or b:find"^%s*$" or
          flat:find"^%s*fn%s+[%w_]" or                          -- fn f(a) is a statement; fn(a) is not
          flat:find"^%s*function%s+[%w_]" or
          STMT:find(" "..flat:match"^%s*([%w_]*)".." ", 1, true)) and "" or "return " end

function block(s,kw,open) -- kw hdr { body } -> kw hdr open body end
  return (s:gsub("(%f[%w]"..kw.."%f[%W])([^\n]-)(%s)(%b{})", function(k,hdr,ws,b)
    if hdr:find"%f[%w]then%f[%W]" or hdr:find"%f[%w]do%f[%W]" then
      return k..block(hdr..ws..b, kw, open) end                 -- then/do style: that { is a table; look on
    return k..hdr..ws..open.." "..blocks(b:sub(2,-2))..(open=="do" and " end" or " \2") end)) end

function blocks(s)
  s = s:gsub("(%f[%w]fn%f[%W]%s*[%w_.:]*%s*%b())(%s*)(%b{})", function(head,ws,b)
        b = b:sub(2,-2); return head..ws..ret(b)..blocks(b).." end" end)
  for kw,open in pairs{["if"]="then", ["elseif"]="then", ["while"]="do", ["for"]="do"} do
    s = block(s,kw,open) end
  return (s:gsub("(%f[%w]else%f[%W]%s*)(%b{})", function(k,b)
            return k..blocks(b:sub(2,-2)).." end" end)) end

function comp(b,    e,vars,it,k,v)
  e,vars,it = b:sub(2,-2):match"^%s*(.-)%s+for%s+([%w_,%s]-)%s+in%s+(.-)%s*$"
  if e then
    e   = e:gsub("%b[]",comp)
    k,v = e:match"^(.-)|(.+)$"
    return ("(function(    __u) __u={} for %s in %s do __u[%s]=%s end return __u end)()")
           :format(vars, it, k or "1+#__u", k and v or e) end end

function fun(s)
  hid = {}
  s = s:gsub("%-%-%[%[.-%]%]", hide)                            -- --[[ block comment ]]
       :gsub("%[%[.-%]%]", hide)                                -- [[long string]]
       :gsub('"[^\n"]*"', hide)                                 -- "sigils safe in here: := *t [x for y]"
       :gsub("'[^\n']*'", hide)                                 -- 'same for single quotes'
       :gsub("%-%-[^\n]*", hide)                                -- -- line comment
  -- bare loops over a name: `in` = pairs, `of` = ipairs; 1 var = value, 2 = key,value.
  -- Needs the bare name followed by `{` (or `]` in a comprehension), so
  -- `in pairs(t)`, `in next,t`, `in iter() do` all still pass verbatim.
  s = s:gsub("(%f[%w]for%s+)([%w_]+%s*,%s*[%w_]+)%s+of%s+([%w_%.]+)", "%1%2 in ipairs(%3)")   -- for k,v of t
       :gsub("(%f[%w]for%s+)([%w_]+)%s+of%s+([%w_%.]+)", "%1_,%2 in ipairs(%3)")              -- for x of t
       :gsub("(%f[%w]for%s+)([%w_]+%s*,%s*[%w_]+)%s+in%s+([%w_%.]+)(%s*%f[{%]])", "%1%2 in pairs(%3)%4") -- for k,v in t {
       :gsub("(%f[%w]for%s+)([%w_]+)%s+in%s+([%w_%.]+)(%s*%f[{%]])", "%1_,%2 in pairs(%3)%4")            -- for x in t {
  s = s:gsub("(%f[%w]in%f[%W]%s*)%*(%b())", "%1pairs%2")        -- for t in *(rows or{}) -> in pairs(rows or{})
       :gsub("(%f[%w]in%f[%W]%s*)%%(%b())", "%1ipairs%2")       -- for x in %(a or b)    -> in ipairs(a or b)
       :gsub("(%f[%w]in%f[%W]%s*)%*(%b{})", "%1pairs(%2)")      -- for k,v in *{a=1}   -> in pairs({a=1})
       :gsub("(%f[%w]in%f[%W]%s*)%%(%b{})", "%1ipairs(%2)")     -- for x in %{10,20}   -> in ipairs({10,20})
       :gsub("(%f[%w]in%f[%W]%s*)%*([%w_%.]+)", "%1pairs(%2)")  -- for k,v in *t       -> in pairs(t)
       :gsub("(%f[%w]in%f[%W]%s*)%%([%w_%.]+)", "%1ipairs(%2)") -- for x in %d.rows    -> in ipairs(d.rows)
       :gsub("(%f[%w]for%s+)([%w_]+)(%s+in%s+ipairs%()", "%1_,%2%3") -- for x in ipairs(t) -> for _,x in ipairs(t): x=value
       :gsub("%b[]", comp)                                      -- [x*x for x in %t]  [k|v*2 for k,v in *t]  (t[i] untouched)
  s = blocks(s):gsub("\2(%s*else)", "%1"):gsub("\2", "end")     -- if x { a } else { b } -> if x then a else b end
       :gsub("%f[%w]fn%f[%W]", "function")                      -- fn Sym.add(i,v)     -> function Sym.add(i,v) ...explicit end
       :gsub("([%w_][%w_, ]*):=", "local %1=")                  -- x,y := 1,2          -> local x,y = 1,2
  return (s:gsub("\1(%d+)\1", function(n) return hid[tonumber(n)] end)) end -- unhide strings/comments verbatim

table.insert(package.searchers or package.loaders, 2, function(name,    f,s)
  if name:find"%.fun$" then                                     -- require"aa.fun" -> transpile aa.fun; load it
    f = io.open(name)
    if not f then return "\n\tno file '"..name.."'" end
    s = f:read"*a"; f:close()
    return assert(load(fun(s), "@"..name)) end end)

if (arg and arg[0] or ""):find"fun%.lua$" then                  -- only if fun.lua is the script, not a require
  for _,x in ipairs(arg) do require((x:gsub("%.lua$",""))) end end
