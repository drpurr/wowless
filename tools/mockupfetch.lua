-- local addition (wow-ui-mockup): write raw CASC files (BLP, TTF) by FileDataID or path.
-- usage (from build/): ./mockupfetch <product> <outdir> <id-or-path>...
-- Writes <outdir>/<id-or-path with / kept>; prints "ok <key>" or "missing <key>".
local product, outdir = arg[1], arg[2]
assert(product and outdir, 'usage: mockupfetch <product> <outdir> <id-or-path>...')
local build = dofile('runtime/products/' .. product .. '/build.lua')
local fetch = require('tactless')(product, build.hash)
if not fetch then
  print('unable to open ' .. build.hash)
  os.exit(1)
end
local path = require('path')
for i = 3, #arg do
  local key = arg[i]
  local id = tonumber(key)
  local name = id and tostring(id) or key:lower():gsub('\\', '/')
  local content = fetch(id or name)
  if content then
    local out = path.join(outdir, name)
    path.mkdir(path.dirname(out), true)
    local f = assert(io.open(out, 'wb'))
    f:write(content)
    f:close()
    print('ok ' .. key)
  else
    print('missing ' .. key)
  end
end
