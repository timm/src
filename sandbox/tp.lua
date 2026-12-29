#!/usr/bin/env lua
-- tp.lua : a shell for transpilers. It holds a table: extension -> fun.
-- From then on, any file with that extension goes through that fun.
--   tp = require"tp"
--   tp.exp = function(s) return s end   text of a .exp file in; Lua out
--   lua tp.lua mine.lua aa.exp          mine.lua sets tp.exp; run aa.exp
--   require"aa.exp"                     in any file: transpile; load it
--   lua tp.lua aa.fn                    .fn is built in: see tp.fn
-- Files with other extensions (and .lua) load as Lua always loads them.
local tp,hid,hide,hide1,show = {}

-- .fn files -------------------------------------------------------------
--   fn f(a) body od    ->  function f(a) body end
--   fn(a) ! a+1 od     ->  function(a) return a+1 end
--   if x do ! y od     ->  if x then return y end
--   x,y := 1,2         ->  local x,y = 1,2
-- So fn, od are reserved, even as fields (t.od will not load).
-- The long words (function, return, then, end) still work.
local KW   = {fn="function", od="end"}
local OPEN = {["if"]="then", ["elseif"]="then",
              ["while"]="do", ["for"]="do"}

local function words(s,    todo) -- short words -> Lua's words
  todo = {} -- what the next "do" means; innermost last
  return (s:gsub("%f[%w_]%a+%f[^%w_]", function(w)
    if     OPEN[w]   then todo[1+#todo] = OPEN[w]
    elseif w=="then" then table.remove(todo)
    elseif w=="do"   then return table.remove(todo) or "do" end
    return KW[w] end)) end

local function locals(s) -- a,b := -> local a,b =
  return (s:gsub("([%w_][%w_,%s]*):=", function(pre,    names,x)
    pre,names = pre:match"^(.-)([%w_]+%s*)$"
    while pre:find",%s*$" do -- names may follow other words
      pre,x = pre:match"^(.-)([%w_]+%s*,%s*)$"; names = x..names end
    return pre.."local "..names.."=" end)) end

function tp.fn(s)
  return show((locals(words(hide(s))):gsub("!", " return "))) end

-- generic shell ---------------------------------------------------------
function hide1(x) -- x -> a mark: \1n\1
  hid[1+#hid] = x; return "\1"..#hid.."\1" end

function hide(s) -- strings, comments -> marks: safe from any gsub
  hid = {}
  return (s:gsub("%-%-%[%[.-%]%]",hide1):gsub("%[%[.-%]%]",hide1)
           :gsub('"[^\n"]*"',hide1):gsub("'[^\n']*'",hide1)
           :gsub("%-%-[^\n]*",hide1)) end

function show(s,    n) -- put back what was hidden (marks may nest)
  repeat s,n = s:gsub("\1(%d+)\1",
                      function(i) return hid[tonumber(i)] end) until n==0
  return s end

local function search(name,    fun,f,s) -- tell require what to transpile
  fun = tp[name:match"%.(%w+)$"]; f = fun and io.open(name)
  if f then s = f:read"*a"; f:close()
            return assert(load(fun(s), "@"..name)) end end

package.loaded.tp = tp  -- so require"tp" finds this table
table.insert(package.searchers or package.loaders, 2, search)

-- handle all the .ext files in the cli to lua
if (arg and arg[0] or ""):find"tp%.lua$" then
  for _,x in ipairs(arg) do require((x:gsub("%.lua$",""))) end end

return tp
