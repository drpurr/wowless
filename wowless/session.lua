-- local addition (wow-ui-mockup): handle one request at a time in a zygote session.
local json = require('cjson').new()
local ext = require('wowless.ext')
local isascii = ext.isascii
local tablekeys = ext.tablekeys
json.decode_array_with_array_mt(true)
json.decode_invalid_numbers(false)
json.encode_number_precision(16)

local function applyScreen(screen, modules)
  if screen == nil then
    return
  end
  assert(type(screen) == 'table', 'expected a screen object')
  for _, key in ipairs({ 'width', 'height', 'uiScale' }) do
    local value = screen[key]
    assert(type(value) == 'number' and value > 0 and value < math.huge, 'invalid screen ' .. key)
  end
  local uiparent = assert(modules.uiobjects.UserData(modules.env.genv.UIParent))
  modules.system.SetScreen(screen.width, screen.height, screen.uiScale)
  modules.region.UpdateScreenRect()
  for _, object in pairs(modules.uiobjects.userdata) do
    if object.anchoredBy then
      modules.dirty.SetDirty(object)
    end
  end
  uiparent:SetScale(screen.uiScale)
  local setCVar = modules.cvars['C_CVar.SetCVar']
  setCVar('uiScale', tostring(screen.uiScale))
  setCVar('useUiScale', '1')
end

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

-- local addition (wow-ui-mockup): list all frames, including hidden and unanchored ones.
local function listFrames(modules)
  local genv = modules.env.genv
  local globals = tablekeys(genv, true)
  local debugNames = {}
  local parentKeys = {}
  local function getParentKey(frame)
    local parent = frame.parent
    local keys = parentKeys[parent]
    if not keys then
      keys = tablekeys(parent.luarep)
      parentKeys[parent] = keys
    end
    return keys[frame.luarep]
  end
  local strings = {}
  local function clean(s)
    local value = strings[s]
    if not value then
      value = isascii(s) and s or utf8(s)
      strings[s] = value
    end
    return value
  end
  local getDebugName = modules.uiobjects.GetDebugName
  local function debugName(frame)
    local name = debugNames[frame]
    if not name then
      name = clean(frame.name or getDebugName(frame, getParentKey, debugName))
      debugNames[frame] = name
    end
    return name
  end
  local frames = setmetatable({}, json.array_mt)
  local objectTypes = {}
  local getObjectType = modules.uiobjecttypes.GetObjectType
  local isVisible = modules.visibility.IsVisible
  for frame in modules.xmleval.frames:entries() do
    local parent = frame.parent
    local objectType = objectTypes[frame.type]
    if not objectType then
      objectType = getObjectType(frame)
      objectTypes[frame.type] = objectType
    end
    local global = frame.name
    if global == nil or rawget(genv, global) ~= frame.luarep then
      global = globals[frame.luarep]
    end
    local name = debugName(frame)
    frames[#frames + 1] = {
      name = name,
      global = global and (global == frame.name and name or clean(global)) or json.null,
      type = objectType,
      owner = frame.owner and clean(frame.owner) or 'Blizzard',
      shown = not not frame.shown,
      visible = isVisible(frame),
      parent = parent and debugName(parent) or json.null,
    }
  end
  return frames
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
    -- local addition (wow-ui-mockup): listing reads host objects without entering the sandbox.
    if type(request) == 'table' and request.cmd == 'frames' then
      -- Keep incremental GC of the inherited UI heap out of this bulk read.
      collectgarbage('stop')
      local listed, frames = pcall(listFrames, modules)
      collectgarbage('restart')
      assert(listed, frames)
      return { ok = true, frames = frames }
    end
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

return {
  applyScreen = applyScreen,
  handle = handle,
}
