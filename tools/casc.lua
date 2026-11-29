-- usage: casc <storage> [<outdir> <fdid>...]
-- <storage> is the install's game folder with the product, e.g. '/path/World of Warcraft*wowf'.
-- local addition (wow-ui-mockup): export files by FileDataID from a local install (for files the CDN withholds).
local storage = require('tools.casclib')(arg[1])
local outdir = arg[2]
for i = 3, #arg do
  local fdid = assert(tonumber(arg[i]), 'not a FileDataID: ' .. arg[i])
  local data, err = storage:read(fdid)
  if data then
    local f = assert(io.open(outdir .. '/' .. fdid, 'wb'))
    f:write(data)
    f:close()
    print('ok ' .. fdid)
  else
    print('missing ' .. fdid .. ' (casc error ' .. tostring(err) .. ')')
  end
end
