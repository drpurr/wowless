local ext = require('wowless.ext')
local setglobaltable = ext.setglobaltable
local sorted = require('pl.tablex').sort

--[[
This function is very magical.

Some elune functionality, like securecall, hooksecurefunc, and
loadstring, depend on the global table of the Lua state. In wowless
we need that to be the sandbox environment. So we override the
global table, scoped to a particular runner invocation.

This does not affect wowless framework code. Any globals it
references from Lua are done via the environment table, which
remains unchanged from when it was (pre)loaded.

Framework code should not itself be loaded via loadstring within
this context, since loadstring'd code is born with an environment
pointing to the current global table (the sandbox), not the host
environment.
]]
local function withglobaltable(t, f)
  local oldsmt = getmetatable('')
  local oldt = setglobaltable(t)
  debug.setmetatable('', {
    __index = t.string,
  })
  local success, ret = pcall(f)
  debug.setmetatable('', oldsmt)
  setglobaltable(oldt)
  assert(success, ret)
  return ret
end

-- Eagerly load this module since it writes to the global table and
-- thus withglobaltable interferes with it.
require('lfs')

local function run(cfg)
  assert(cfg, 'missing configuration')
  assert(cfg.product, 'missing product')
  local json
  if cfg.zygote then
    assert(ext.fork, '--zygote requires Linux')
    json = require('cjson')
  end
  local loglevel = cfg.loglevel or 0
  local time0 = os.clock()
  if cfg.output then
    io.output(cfg.output)
  elseif cfg.zygote then
    io.output(io.stderr)
  end
  local function log(level, fmt, ...)
    if level <= loglevel then
      io.write(string.format('[%.3f] ' .. fmt .. '\n', os.clock() - time0, ...))
    end
  end
  local path = require('path')
  local function normalizeAddonDirs(dirs)
    local result = {}
    for _, d in ipairs(dirs or {}) do
      local dd = path.basename(d) == '' and path.dirname(d) or d
      table.insert(result, dd)
    end
    return result
  end
  local otherAddonDirs = normalizeAddonDirs(cfg.otherAddonDirs)
  local signedAddonDirs = normalizeAddonDirs(cfg.signedAddonDirs)
  local modules = require('wowless.modules')({
    datalua = require('build.products.' .. cfg.product .. '.data'),
    loadercfg = {
      otherAddonDirs = otherAddonDirs,
      rootDir = cfg.dir,
      signedAddonDirs = signedAddonDirs,
    },
    log = log,
    loglevel = cfg.loglevel or 0,
    maxErrors = cfg.maxErrors or math.huge,
  })
  local xmleval = modules.xmleval
  local loader = modules.loader
  local system = modules.system
  local genv = modules.env.genv
  local datalua = modules.datalua
  local runnercfg = datalua.config.runner or {}
  require('wowless.env').init(modules, not cfg.dir)
  if cfg.zygote then
    genv.__wowless.printf = function(fmt, ...)
      io.write(string.format(fmt, ...))
    end
  end
  if cfg.trackenums then
    for ek, ev in pairs(genv.Enum) do
      setmetatable(ev, {
        __newindex = function(t, k, v)
          log(0, 'TRACKENUMS %s VALUE %s %s', v == nil and 'DELETING' or 'WRITING', ek, k)
          rawset(t, k, v)
        end,
      })
    end
    local enums = genv.Enum
    genv.Enum = setmetatable({}, {
      __index = enums,
      __newindex = function(_, k, v)
        log(0, 'TRACKENUMS %s %s', v == nil and 'DELETING' or 'WRITING', k)
        enums[k] = v
      end,
    })
  end
  for k, v in pairs(modules.uiobjectloader(modules)) do
    modules.uiobjecttypes.Add(k, v)
  end
  modules.luaobjects.LoadTypes(modules)
  modules.events.LoadEvents(modules)
  if runnercfg.implicitgodframes then
    local uiparent = modules.api.CreateFrame('Frame', 'UIParent')
    modules.points.SetAllPointsInternal(uiparent)
    local worldframe = modules.api.CreateFrame('Frame', 'WorldFrame')
    -- WORLD is a real frameStrata value, but only WorldFrame has it,
    -- confirmed against a real client; matches the XML-tag path in
    -- xmleval.lua's loadElement.
    worldframe.frameStrata = 'WORLD'
    modules.points.SetAllPointsInternal(worldframe)
  end
  local SendEvent = modules.events.SendEvent
  local function login()
    system.LogIn()
    SendEvent('PLAYER_LOGIN')
    SendEvent('UPDATE_CHAT_WINDOWS')
    SendEvent('VARIABLES_LOADED')
    SendEvent('PLAYER_ENTERING_WORLD', true, false)
    SendEvent('TRIAL_STATUS_UPDATE')
    SendEvent('DISPLAY_SIZE_CHANGED')
    SendEvent('SPELLS_CHANGED')
    if datalua.events.COOLDOWN_VIEWER_DATA_LOADED then
      SendEvent('COOLDOWN_VIEWER_DATA_LOADED')
    end
    if datalua.events.COMBAT_LOG_APPLY_FILTER_SETTINGS then
      SendEvent('COMBAT_LOG_APPLY_FILTER_SETTINGS', {
        colors = {
          unitColoring = {},
        },
        filters = {},
        settings = {},
      })
    end
  end

  -- local addition (wow-ui-mockup): share the dump schema between YAML and session JSON.
  local function frameData(root)
    local render = require('wowless.render')
    local screenWidth, screenHeight = system.GetScreenWidth(), system.GetScreenHeight()
    return render.frames2rects(xmleval.frames, cfg.product, screenWidth, screenHeight, cfg.zygote, root)
  end

  local function dumpFrame()
    return require('wowapi.yaml').pprint(frameData())
  end

  -- local addition (wow-ui-mockup): fork before unsigned addons and login mutate the UI.
  if cfg.zygote then
    withglobaltable(genv, loader.loadFrameXml)
    -- Reclaim FrameXML's temporary allocations before children inherit the heap.
    collectgarbage('collect')
    assert(io.flush())
    -- local addition (wow-ui-mockup): keep unread pipe bytes available to either process after fork.
    assert(io.stdin:setvbuf('no'))
    local function writeReply(line)
      assert(io.stdout:write(line, '\n'))
      assert(io.stdout:flush())
    end
    local session = require('wowless.session')
    local function sessionDump(name)
      local root
      if name then
        local frame = genv[name]
        root = type(frame) == 'table' and modules.uiobjects.UserData(frame)
        assert(xmleval.frames:has(root), 'unknown frame: ' .. name)
      end
      return frameData(root)
    end
    local function withglobals(fn)
      return withglobaltable(genv, fn)
    end
    for line in io.stdin:lines() do
      local start = ext.monotonic()
      local pid = ext.fork()
      if pid == 0 then
        time0 = os.clock()
        -- The child is short-lived, and GC would dirty pages from the snapshot.
        collectgarbage('stop')
        local ok, err = xpcall(function()
          local request = json.decode(line)
          assert(type(request) == 'table', 'expected a request object')
          -- local addition (wow-ui-mockup): keep one-shot output when out is supplied.
          if request.out ~= nil then
            assert(
              type(request.out) == 'string' and request.out ~= '' and not request.out:find('%z'),
              'invalid out path'
            )
          end
          assert(type(request.addons) == 'table', 'expected an addons array')
          for i, dir in pairs(request.addons) do
            assert(type(i) == 'number', 'expected an addons array')
            assert(type(dir) == 'string' and dir ~= '' and not dir:find('%z'), 'invalid addon path')
          end
          local loginStart = ext.monotonic()
          withglobals(function()
            session.applyScreen(request.screen, modules)
            -- local addition (wow-ui-mockup): record ownership only for interactive sessions.
            if request.out == nil then
              xmleval.TrackFrameOwners()
            end
            loader.loadUserAddons(normalizeAddonDirs(request.addons))
            login()
            log(1, 'done with login events')
            if request.out then
              local contents = dumpFrame()
              local file = assert(io.open(request.out, 'wb'))
              assert(file:write(contents))
              assert(file:close())
            end
          end)
          -- local addition (wow-ui-mockup): the child owns the pipe until quit or EOF.
          if request.out == nil then
            collectgarbage('restart')
            writeReply(json.encode({ ok = true, ready = true, ms = ext.monotonic() - loginStart }))
            for command in io.stdin:lines() do
              local reply, quit = session.handle(command, modules, sessionDump, withglobals, ext.monotonic)
              writeReply(reply)
              if quit then
                break
              end
            end
          end
        end, debug.traceback)
        if not ok then
          io.stderr:write(tostring(err), '\n')
          io.stderr:flush()
        end
        local flushed = io.flush()
        ext._exit(ok and flushed and 0 or 1)
      end
      local status = ext.waitpid(pid)
      writeReply(json.encode({ pid = pid, status = status, ms = ext.monotonic() - start }))
    end
    return
  end

  return withglobaltable(genv, function()
    loader.loadAddons()

    local CallSafely = modules.security.CallSafely
    local CallSandbox = modules.security.CallSandbox
    local NextFrame = modules.mainloop.NextFrame
    local UserData = modules.uiobjects.UserData

    login()
    if cfg.frame0 and cfg.output then
      local function doit(name)
        local fn = path.join(path.dirname(cfg.output), name .. '.yaml')
        require('pl.file').write(fn, dumpFrame())
      end
      doit('frame0')
      doit('frame1')
      if genv.ToggleTalentFrame then
        CallSandbox(genv.ToggleTalentFrame)
        doit('frame1')
      end
      os.exit(0)
    end

    local scripts = {
      bindings = function()
        local skip = runnercfg.skip_bindings or {}
        local bindings = modules.bindings.bindings
        if cfg.dir then
          for name in pairs(skip) do
            CallSafely(function()
              assert(bindings[name], 'missing skip_bindings ' .. name)
            end)
          end
        end
        for name, fn in sorted(bindings) do
          if skip[name] then
            log(2, 'skipping binding %s per config', name)
            skip[name] = nil
          else
            log(2, 'firing binding %s', name)
            CallSandbox(fn, 'down')
            CallSandbox(fn, 'up')
          end
        end
      end,
      clicks = function()
        for frame in xmleval.frames:entries() do
          if frame:IsObjectType('button') and frame:IsVisible() then
            log(2, 'clicking %s', frame:GetDebugName())
            CallSafely(frame.Click, frame)
          end
        end
      end,
      combat = function()
        NextFrame(1)
        SendEvent('PLAYER_REGEN_DISABLED')
        NextFrame(1)
        SendEvent('PLAYER_REGEN_ENABLED')
      end,
      emotes = function()
        local cmds = {}
        for k, v in pairs(genv) do
          cmds[v] = k:match('^EMOTE%d+_CMD%d+$') or nil
        end
        for cmd in sorted(cmds) do
          log(2, 'firing emote chat command %s', cmd)
          modules.macrotext.RunMacroText(cmd)
        end
      end,
      enterleave = function()
        for frame in xmleval.frames:entries() do
          if frame:IsVisible() then
            log(2, 'enter/leave %s', frame:GetDebugName())
            modules.scripts.RunScript(frame, 'OnEnter', true)
            modules.scripts.RunScript(frame, 'OnLeave', true)
          end
        end
      end,
      events = function()
        local eventBlacklist = {
          INSPECT_HONOR_UPDATE = true, -- INSPECTED_UNIT shenanigans
          INSTANCE_LOCK_START = true,
          INSTANCE_LOCK_WARNING = true,
          MAIL_INBOX_UPDATE = true, -- InboxFrame.openMailID not set when it should be
          OPEN_MASTER_LOOT_LIST = true,
          PLAYER_LOGIN = true,
          PLAYER_LOGOUT = true,
          STORE_GUILD_MASTER_INFO_RECEIVED = true, -- SelectedRealm shenanigans
          UPDATE_MASTER_LOOT_LIST = true,
          VARIABLES_LOADED = true,
        }
        local skip = runnercfg.skip_events or {}
        for k, v in sorted(datalua.events) do
          if not eventBlacklist[k] and not skip[k] and v.nullary then
            SendEvent(k)
          end
        end
      end,
      loot = function()
        SendEvent('LOOT_READY', false)
        if datalua.config.runtime.send_isfromitem then
          SendEvent('LOOT_OPENED', false, false)
        else
          SendEvent('LOOT_OPENED', false)
        end
        SendEvent('LOOT_CLOSED')
      end,
      macrotext = function()
        local b = genv.ActionButton1
        if b then
          b = UserData(b)
          b:SetAttribute('type', 'macro')
          b:SetAttribute('macrotext', '/startattack')
          b:Click()
          b:SetAttribute('macrotext', '/stopattack')
          b:Click()
          b:SetAttribute('macrotext', '/startattack\n/stopattack')
          b:Click()
        end
      end,
      slashcmds = function()
        local cmds = {}
        for k, v in pairs(genv) do
          local cmd = k:match('^SLASH_(.+)1$')
          if cmd then
            cmds[cmd] = v
          end
        end
        if cfg.dir then
          for k in pairs(runnercfg.skip_slashcmds or {}) do
            CallSafely(function()
              assert(cmds[k], 'missing skip_slashcmd ' .. k)
            end)
            cmds[k] = nil
          end
        end
        for k, v in sorted(cmds) do
          log(2, 'firing chat command ' .. k .. ' via ' .. v)
          modules.macrotext.RunMacroText(v)
        end
      end,
      update = function()
        for i = 1, 12 do
          NextFrame(math.pow(2, i))
        end
        for _ = 1, 10 do
          NextFrame(0.1)
        end
      end,
    }
    local defaultScripts = {
      'clicks',
      'combat',
      'update',
      'enterleave',
      'loot',
      'macrotext',
      'bindings',
      'slashcmds',
      'emotes',
      'events',
    }
    for _, script in ipairs(cfg.scripts and { strsplit(',', cfg.scripts) } or defaultScripts) do
      local fn = scripts[script]
      if fn then
        log(1, 'running script %s', script)
        fn()
      end
    end

    SendEvent('PLAYER_LOGOUT')
    loader.saveAllVariables()

    -- Last ditch invariant check.
    for _, obj in pairs(modules.uiobjects.userdata) do
      assert(UserData(obj.luarep) == obj)
      for k, v in pairs(obj) do
        assert(type(v) ~= 'table' or (k ~= 'luarep' and k ~= 'forbiddenrep') == not UserData(v), k)
      end
    end
    assert(issecure(), 'wowless bug: framework is tainted')

    return modules
  end)
end

return {
  run = run,
}
