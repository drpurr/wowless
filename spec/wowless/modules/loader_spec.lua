-- local addition (wow-ui-mockup): check addon registration after FrameXML.
describe('loader', function()
  local dir = require('pl.dir')
  local file = require('pl.file')
  local path = require('path')
  it('loads signed addons first and resolves dependencies between late addons', function()
    local root = os.tmpname()
    assert(os.remove(root))
    local ok, err = pcall(function()
      local function addon(name, toc)
        local addonDir = path.join(root, name)
        assert(dir.makepath(addonDir))
        assert(file.write(path.join(addonDir, name .. '.toc'), toc))
        return addonDir
      end
      local signed = addon('FrameXml', '')
      local loaded = {}
      local owners = {}
      local loader = require('wowless.modules.loader')(
        { addons = {} },
        {
          product = 'test',
          config = { toc = { gametype = 'test', family = 'test', excludedgametypes = {} } },
          cvars = { agentuid = { default = 'test' } },
        },
        { genv = {} },
        {
          SendEvent = function(event, name)
            if event == 'ADDON_LOADED' then
              table.insert(loaded, name)
            end
          end,
        },
        { signedAddonDirs = { signed } },
        function() end,
        {
          LoadFile = function(name, ...)
            owners[name] = select(7, ...)
          end,
        }
      )
      loader.loadFrameXml()
      assert.same({ 'FrameXml' }, loaded)
      assert.same({ false, 'MISSING' }, { loader.loadAddon('First') })
      local first = addon('First', '## Dependencies: FrameXml, Second\n')
      local second = addon('Second', '')
      loader.loadUserAddons({ first, second })
      assert.same({ 'FrameXml', 'Second', 'First' }, loaded)
      -- local addition (wow-ui-mockup): signed and unsigned files carry their creation provenance.
      assert.same({ FrameXml = 'Blizzard', First = 'First', Second = 'Second' }, owners)
    end)
    assert(dir.rmtree(root))
    assert(ok, err)
  end)
end)
