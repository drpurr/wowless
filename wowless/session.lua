-- local addition (wow-ui-mockup): handle one request at a time in a zygote session.
local json = require('cjson').new()
json.decode_array_with_array_mt(true)
json.decode_invalid_numbers(false)
json.encode_number_precision(16)

local function utf8(s)
  return (s:gsub('[\128-\255][\128-\191]*', function(bytes)
    local a, b = bytes:byte(1, 2)
    local n = #bytes
    if
      (n == 2 and a >= 194 and a <= 223)
      or (n == 3 and a >= 224 and a <= 239 and (a ~= 224 or b >= 160) and (a ~= 237 or b <= 159))
      or (n == 4 and a >= 240 and a <= 244 and (a ~= 240 or b >= 144) and (a ~= 244 or b <= 143))
    then
      return bytes
    end
    return '�'
  end))
end

local arrays = { ancestors = true, frames = true, points = true, regions = true }
local function sanitizeDump(t)
  for k, v in pairs(t) do
    local kind = type(v)
    if kind == 'table' then
      if arrays[k] then
        setmetatable(v, json.array_mt)
      end
      sanitizeDump(v)
    elseif kind == 'number' and (v ~= v or math.abs(v) == math.huge) then
      t[k] = json.null
    elseif kind == 'string' then
      t[k] = utf8(v)
    end
  end
  return t
end

local function stringify(...)
  local results = setmetatable({}, json.array_mt)
  for i = 1, select('#', ...) do
    results[i] = utf8(tostring((select(i, ...))))
  end
  return results
end

local function eval(code, CallSandbox)
  -- A tainted chunk and its nested closures behave like insecure addon code.
  debug.setnewclosuretaint('ZygoteEval')
  local fn, err = loadstring_untainted(' ' .. code, '=zygote eval')
  debug.setnewclosuretaint(nil)
  assert(fn, err)
  -- Catch errors inside CallSandbox, whose error handler consumes the message.
  local run = setfenv(function()
    return stringify(fn())
  end, getfenv(fn))
  local called, ok, result = CallSandbox(pcall, run)
  assert(called, 'could not run eval')
  if not ok then
    error(type(result) == 'string' and result or type(result) .. ' error', 0)
  end
  return result
end

local function dispatch(request, modules, dump)
  assert(type(request) == 'table' and getmetatable(request) ~= json.array_mt, 'expected a command object')
  local cmd = request.cmd
  if cmd == 'eval' then
    assert(type(request.code) == 'string', 'expected Lua code')
    return { ok = true, results = eval(request.code, modules.security.CallSandbox) }
  elseif cmd == 'dump' then
    assert(request.frame == nil or type(request.frame) == 'string', 'expected a frame name')
    return { ok = true, dump = sanitizeDump(dump(request.frame)) }
  elseif cmd == 'tick' then
    local seconds = request.seconds
    assert(type(seconds) == 'number' and seconds >= 0 and seconds < math.huge, 'expected finite nonnegative seconds')
    modules.mainloop.NextFrame(seconds)
  elseif cmd == 'event' then
    assert(type(request.name) == 'string' and request.name ~= '', 'expected an event name')
    local args = request.args
    assert(args == nil or getmetatable(args) == json.array_mt, 'expected an args array')
    args = args or {}
    local n = #args
    for i = 1, n do
      if args[i] == json.null then
        args[i] = nil
      end
    end
    modules.events.SendEvent(request.name, unpack(args, 1, n))
  elseif cmd ~= 'quit' then
    error('unknown command')
  end
  return { ok = true }
end

local function handle(line, modules, dump, withglobals, monotonic)
  local start = monotonic()
  local quit = false
  local ok, reply = pcall(function()
    local request = json.decode(line)
    local result = withglobals(function()
      return dispatch(request, modules, dump)
    end)
    quit = request.cmd == 'quit'
    return result
  end)
  if not ok then
    reply = { ok = false, error = utf8(type(reply) == 'string' and reply or type(reply) .. ' error') }
  end
  reply.ms = monotonic() - start
  return json.encode(reply), quit
end

return handle
