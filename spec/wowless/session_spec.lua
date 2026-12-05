-- local addition (wow-ui-mockup): exercise session requests without loading FrameXML.
describe('wowless.session', function()
  local handle = require('wowless.session')
  local json = require('cjson').new()
  json.decode_array_with_array_mt(true)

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
