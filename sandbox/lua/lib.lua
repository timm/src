-- lib.lua : small functions that keep the other files short.
-- Every def below lands in _ENV (reads fall back to _G), so it
-- needs no "local", and the last line exports the lot.
-- Names after a wide gap in an argument list are locals.
local _ENV = setmetatable({}, {__index = _G})
if setfenv then setfenv(1, _ENV) end -- same trick, Lua 5.1

floor = math.floor

-- ## objects ---------------------------------------------------
-- Make t an instance of mt.
function new(mt,t) mt.__index = mt; return setmetatable(t,mt) end

-- ## lists -----------------------------------------------------
-- Add x to the end of t; return x.
function push(t,x) t[1+#t] = x; return x end

-- List of f(x), for x in list t. Skips nils, so it also filters.
function map(t,f,    u)
  u = {}; for _,x in ipairs(t) do u[1+#u] = f(x) end
  return u end

-- List of f(k,v), for all pairs in t, in any order. Skips nils.
function kap(t,f,    u)
  u = {}; for k,v in pairs(t) do u[1+#u] = f(k,v) end
  return u end

-- Sort t in place; return t.
function sort(t,f) table.sort(t,f); return t end

-- ## strings ---------------------------------------------------
-- Round to n (default 2) places. Whole numbers lose their ".0".
function round(x,n)
  if x % 1 == 0 then return floor(x) end
  n = 10^(n or 2)
  x = floor(x*n + 0.5)/n
  return x % 1 == 0 and floor(x) or x end

-- Anything to string. Keys starting with "_" stay hidden.
function show(x,    u)
  if type(x) == "number" then return tostring(round(x)) end
  if type(x) ~= "table"  then return tostring(x) end
  u = #x > 0 and map(x,show) or sort(kap(x, function(k,v)
        k = tostring(k)
        if k:sub(1,1) ~= "_" then
          return ":"..k.." "..show(v) end end))
  return "{"..table.concat(u," ").."}" end

-- String to number, boolean, or trimmed string.
function thing(s)
  s = s:match"^%s*(.-)%s*$"
  return tonumber(s) or s=="True" or (s~="False" and s) end

-- ## files -----------------------------------------------------
-- Expand a leading $MOOT (default ~/gits/moot).
function path(s)
  return (s:gsub("^%$MOOT", function()
    return os.getenv"MOOT" or
           os.getenv"HOME".."/gits/moot" end)) end

-- Iterate over the rows of a csv file, cells coerced by thing.
function csv(file,    lines,s)
  lines = io.lines(path(file))
  return function(    row)
    for line in lines do
      s = line:gsub("^\239\187\191",""):match"^%s*(.-)%s*$"
      if s ~= "" then
        row = {}
        for x in (s..","):gmatch"([^,]*)," do
          push(row, thing(x)) end
        return row end end end end

return _ENV
