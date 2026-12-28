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
--   fn f(a) body end   ->  function f(a) body end
--   fn(a) a+1 end      ->  function(a) return a+1 end
-- A function on one line, whose body is one bare expression, returns it.
local STMT = " return if for while local do repeat break goto "
local function word(w) return "%f[%w_]"..w.."%f[^%w_]" end
local FN = "("..word"function".."%s*([%w_.:]*)%s*%b())([^\n]-)"
           ..word"end"

local function ret(b,    flat) -- " return", if b is one bare expression
  flat = b:gsub("%b()",""):gsub("%b{}",""):gsub("%b[]","")
  return (flat:find"[;\2]" or flat:find"[^=<>~]=[^=]" or b:find"^%s*$"
          or STMT:find(" "..flat:match"^%s*([%w_]*)".." ", 1, true))
         and "" or " return" end

local function fns(s) -- one-line functions, innermost first; hide each
  return s:gsub(FN, function(head,name,b)
    if b:find(word"function") then return head..fns(b.."end") end
    b = head..ret(b)..b.."end"
    return hide1(b, name=="" and "\1" or "\2") end) end

function tp.fn(s,    n)
  s = hide(s):gsub(word"fn", "function")
  repeat n = #hid; s = fns(s) until n == #hid
  return show(s) end

-- generic shell ---------------------------------------------------------
function hide1(x,m) -- x -> a mark: \1n\1 (or \2n\2, for a statement)
  m = m or "\1"; hid[1+#hid] = x; return m..#hid..m end

function hide(s) -- strings, comments -> marks: safe from any gsub
  hid = {}
  return (s:gsub("%-%-%[%[.-%]%]",hide1):gsub("%[%[.-%]%]",hide1)
           :gsub('"[^\n"]*"',hide1):gsub("'[^\n']*'",hide1)
           :gsub("%-%-[^\n]*",hide1)) end

function show(s,    n) -- put back what was hidden (marks may nest)
  repeat s,n = s:gsub("[\1\2](%d+)[\1\2]",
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
