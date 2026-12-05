-- local addition (wow-ui-mockup): exercise session requests without loading FrameXML.
describe('wowless.session', function()
  local session = require('wowless.session')
  local handle = session.handle
  local hlist = require('wowless.hlist')
  local json = require('cjson').new()
  json.decode_array_with_array_mt(true)
  json.encode_number_precision(16)

  local screens = {
    default_screen = { width = 1280, height = 720, scale = '1', client = { 1280, 720, 1280, 720 } },
    -- client values from an in-game /dump at 3440x1440, uiScale 0.66
    probe_screen = {
      screen = { width = 3440, height = 1440, uiScale = 0.66 },
      width = 1834.666666666667,
      height = 768,
      scale = '0.66',
      client = { 2779.7976074219, 1163.6362304688, 3440, 1440 },
    },
  }
  for name, case in pairs(screens) do
    it(name, function()
      local system = require('wowless.modules.system')()
      local dirty = require('wowless.modules.dirty')()
      local region = require('wowless.modules.region')(dirty, nil, system, {})
      local uiparent = setmetatable({
        anchoredBy = {},
        dirty = true,
        width = 0,
        height = 0,
        points = {
          TOPLEFT = { nil, 'TOPLEFT', 0, 0 },
          BOTTOMRIGHT = { nil, 'BOTTOMRIGHT', 0, 0 },
        },
        scale = 1,
        GetEffectiveScale = function(self)
          return self.scale
        end,
        GetScale = function(self)
          return self.scale
        end,
        SetScale = function(self, scale)
          self.scale = scale
        end,
      }, { __index = region })
      local genv = setmetatable({ UIParent = uiparent }, { __index = _G })
      local modules = {
        system = system,
        dirty = dirty,
        region = region,
        env = { genv = genv },
        uiobjects = {
          userdata = { uiparent },
          UserData = function(object)
            return object
          end,
        },
        cvars = require('wowless.modules.cvars')({ cvars = {} }, {}),
        security = {
          CallSandbox = function(fn, ...)
            return true, fn(...)
          end,
        },
      }
      assert.same({ 0, 0, 1280, 720 }, { uiparent:GetScaledRect() })
      local request = json.decode(json.encode({ addons = {}, screen = case.screen }))
      session.applyScreen(request.screen, modules)
      local function command(fields)
        return json.decode((handle(json.encode(fields), modules, function()
          return require('wowless.render').frames2rects(
            hlist(),
            'wowf',
            system.GetRootSize()
          )
        end, function(fn)
          local setglobaltable = require('wowless.ext').setglobaltable
          local previous = setglobaltable(genv)
          local ok, result = pcall(fn)
          setglobaltable(previous)
          assert.is_true(ok, result)
          return result
        end, function()
          return 0
        end)))
      end
      local dump = command({ cmd = 'dump' }).dump
      assert.same({ case.width, case.height }, { dump.screenWidth, dump.screenHeight })
      local width, height, physicalWidth, physicalHeight = unpack(case.client)
      assert.near(width, system.GetScreenWidth(), 1e-3)
      assert.near(height, system.GetScreenHeight(), 1e-3)
      assert.same({ physicalWidth, physicalHeight }, { system.GetPhysicalScreenSize() })
      local rect = json.decode(json.encode({ uiparent:GetScaledRect() }))
      assert.same({ 0, 0, case.width, case.height }, rect)
      assert.same({ ok = true, ms = 0, results = { case.scale } }, command({
        cmd = 'eval',
        code = 'return UIParent:GetScale()',
      }))
    end)
  end

  local cases = {
    eval = {
      command = { cmd = 'eval', code = "return nil, true, 'x', nil" },
      reply = { ok = true, results = { 'nil', 'true', 'x', 'nil' } },
    },
    no_returns = {
      command = { cmd = 'eval', code = '' },
      reply = { ok = true, results = {} },
    },
    runtime_error = { command = { cmd = 'eval', code = "error('probe')" }, error = 'zygote eval:1: probe' },
    syntax_error = { command = { cmd = 'eval', code = 'return )' }, error = 'unexpected symbol' },
    malformed_json = { line = '{', error = 'Expected object key string' },
    non_object = { line = '[]', error = 'expected a command object' },
    unknown_command = { command = { cmd = 'hover' }, error = 'unknown command' },
    invalid_tick = { command = { cmd = 'tick', seconds = -1 }, error = 'expected finite nonnegative seconds' },
    invalid_event_args = { line = '{"cmd":"event","name":"TEST","args":{}}', error = 'expected an args array' },
    invalid_dump_frame = { command = { cmd = 'dump', frame = 2 }, error = 'expected a frame name' },
    tick = { command = { cmd = 'tick', seconds = 0.1 }, reply = { ok = true }, calls = { { tick = 0.1 } } },
    event = {
      line = '{"cmd":"event","name":"TEST","args":[1,null,"hi",null]}',
      reply = { ok = true },
      calls = { { event = 'TEST', count = 4, args = { 1, [3] = 'hi' } } },
    },
    dump = {
      command = { cmd = 'dump', frame = 'Root' },
      reply = {
        ok = true,
        dump = { frames = { { name = 'é�', ancestors = {}, regions = {}, number = json.null } } },
      },
      calls = { { dump = 'Root' } },
    },
    -- local addition (wow-ui-mockup): exercise frame order, provenance, and null fields.
    empty_frames = { command = { cmd = 'frames' }, reply = { ok = true, frames = {} } },
    frames = {
      command = { cmd = 'frames' },
      populated = true,
      reply = {
        ok = true,
        frames = {
          {
            name = 'Root',
            global = 'Root',
            type = 'Frame',
            owner = 'Blizzard',
            shown = false,
            visible = false,
            parent = json.null,
          },
          {
            name = 'Root.Child',
            global = 'Alias',
            type = 'Button',
            owner = 'OwnerTest',
            shown = true,
            visible = false,
            parent = 'Root',
          },
          {
            name = 'Root.Child.Leaf',
            global = json.null,
            type = 'Frame',
            owner = 'eval',
            shown = true,
            visible = false,
            parent = 'Root.Child',
          },
          {
            name = 'OldName',
            global = json.null,
            type = 'Frame',
            owner = 'eval',
            shown = true,
            visible = true,
            parent = json.null,
          },
        },
      },
    },
    quit = { command = { cmd = 'quit' }, reply = { ok = true }, quit = true },
  }

  for name, case in pairs(cases) do
    it(name, function()
      local calls = {}
      local modules = {
        security = {
          CallSandbox = function(fn, ...)
            return true, fn(...)
          end,
        },
        mainloop = {
          NextFrame = function(seconds)
            table.insert(calls, { tick = seconds })
          end,
        },
        events = {
          SendEvent = function(event, ...)
            table.insert(calls, { event = event, args = { ... }, count = select('#', ...) })
          end,
        },
      }
      -- local addition (wow-ui-mockup): use real debug-name and visibility logic with lightweight host frames.
      local parentkey = require('wowless.modules.parentkey')({ config = {} })
      local types = require('wowless.modules.uiobjecttypes')()
      types.Add('frame', { name = 'Frame' })
      types.Add('button', { name = 'Button' })
      local visibility = require('wowless.modules.visibility')({})
      local frames = hlist()
      local genv = {}
      if case.populated then
        local root = { luarep = {}, name = 'Root', shown = false, type = 'frame' }
        local child = { luarep = {}, owner = 'OwnerTest', parent = root, shown = true, type = 'button' }
        local leaf = { luarep = {}, owner = 'eval', parent = child, shown = true, type = 'frame' }
        local old = { luarep = {}, name = 'OldName', owner = 'eval', shown = true, type = 'frame' }
        root.luarep.Child, child.luarep.Leaf = child.luarep, leaf.luarep
        genv.Root, genv.Alias, genv.OldName = root.luarep, child.luarep, {}
        for _, frame in ipairs({ root, child, leaf, old }) do
          frames:insert(frame)
        end
      end
      modules.env = { genv = genv }
      modules.uiobjects = require('wowless.modules.uiobjects')(parentkey, types, visibility)
      modules.uiobjecttypes = types
      modules.visibility = visibility
      modules.xmleval = { frames = frames }
      local function dump(frame)
        table.insert(calls, { dump = frame })
        return { frames = { { name = 'é\255', ancestors = {}, regions = {}, number = math.huge } } }
      end
      local time = 0
      local line, quit = handle(case.line or json.encode(case.command), modules, dump, function(fn)
        return fn()
      end, function()
        time = time + 2
        return time
      end)
      local reply = json.decode(line)
      assert.same(2, reply.ms)
      reply.ms = nil
      if case.error then
        assert.is_true(reply.error:find(case.error, 1, true) ~= nil)
        reply.error = nil
        assert.same({ ok = false }, reply)
      else
        assert.same(case.reply, reply)
      end
      assert.same(case.calls or {}, calls)
      assert.same(case.quit or false, quit)
      if reply.frames then
        assert.same(json.array_mt, getmetatable(reply.frames))
      end
      if reply.results then
        assert.same(json.array_mt, getmetatable(reply.results))
      end
      if reply.dump then
        local frame = reply.dump.frames[1]
        for _, list in ipairs({ reply.dump.frames, frame.ancestors, frame.regions }) do
          assert.same(json.array_mt, getmetatable(list))
        end
      end
    end)
  end
end)
