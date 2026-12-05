local args = (function()
  local parser = require('argparse')()
  parser:argument('product', 'product to fetch')
  parser:flag('-v --verbose', 'verbose')
  return parser:parse()
end)()
local product = args.product

local log = args.verbose and print or function() end

local build = dofile('runtime/products/' .. product .. '/build.lua')
local toccfg = dofile('runtime/products/' .. product .. '/config.lua').toc
local fdids = require('runtime.listfile')

local path = require('path')
path.mkdir('cache')

local fetch = require('tactless')(args.product, build.hash)
if not fetch then
  print('unable to open ' .. build.hash)
  os.exit(1)
end

local function normalizePath(p)
  -- path.normalize does not normalize x/../y to y.
  -- Unfortunately, we need exactly that behavior for Interface_Vanilla etc.
  -- links in per-product TOCs. We hack around it here by adding an extra dir.
  return path.normalize('a/' .. p):sub(3)
end

local function joinRelative(relativeTo, suffix)
  return normalizePath(path.join(path.dirname(relativeTo), suffix))
end

local outdir = path.join('extracts', product)
if path.isdir(outdir) then
  require('pl.dir').rmtree(outdir)
end

local save = (function()
  local saved = {}
  return function(fn, content)
    assert(content, 'attempting to write nil content for ' .. fn)
    if not saved[fn:lower()] then
      log('writing', fn)
      path.mkdir(path.dirname(path.join(outdir, fn)))
      require('pl.file').write(path.join(outdir, fn), content)
      saved[fn:lower()] = true
    end
  end
end)()

local fonts = {} -- local addition (wow-ui-mockup): font= files, saved for text measurement

-- local addition (wow-ui-mockup): the CDN withholds a few db2s for wowf (SpellMisc, Item). wago.tools serves
-- the same file by FileDataID for this exact build; it only fills a gap.
local function wago(fdid)
  if not fdid then
    return nil
  end
  local url = ('https://wago.tools/api/casc/%d?version=%s.%s&download'):format(fdid, build.version, build.build)
  local pipe = io.popen(('curl -sfL -A wowless-fetch %q'):format(url))
  local body = pipe and pipe:read('*a')
  if pipe then
    pipe:close()
  end
  return body ~= '' and body or nil
end
-- local addition (wow-ui-mockup): TOC-listed files the CDN withholds (e.g. Blizzard_UIPanels_Game
-- Mainline/ContainerFrame.lua on wowf 70888) come from a client UI dump when WOWLESS_UI_SOURCE names one.
local uiSource = os.getenv('WOWLESS_UI_SOURCE')
local fromDump = {} -- path:lower() -> content
local unfetched = {}

local processFile = (function()
  local lxp = require('lxp')
  local function doProcessFile(fn, root)
    local content = fetch(fn) or fromDump[fn:lower()]
    if not content then
      return
    end
    save(fn, content)
    if fn:sub(-4) == '.xml' then
      local parser = lxp.new({
        StartElement = function(_, name, attrs)
          local lname = string.lower(name)
          if attrs.font and attrs.font:find('[\\/]') then -- a file path, not a font object name
            fonts[attrs.font:gsub('\\', '/'):lower()] = true
          end
          if (lname == 'include' or lname == 'script') and attrs.file then
            if doProcessFile(joinRelative(fn, attrs.file), root) then
              return true
            end
            return root and doProcessFile(normalizePath(path.join(root, attrs.file)), root)
          end
        end,
      })
      parser:parse(content)
      parser:close()
    end
    return content
  end
  return doProcessFile
end)()

local tocutil = require('wowless.toc')
local tocsuffixes = tocutil.suffixes(toccfg)

local function processTocDir(dir)
  local addonName = path.basename(dir)
  local tocName, tocContent
  for _, suffix in ipairs(tocsuffixes) do
    tocName = path.join(dir, addonName .. suffix .. '.toc')
    tocContent = fetch(tocName)
    if tocContent then
      break
    end
  end
  if tocContent then
    save(tocName, tocContent)
    local files = tocutil.parse(toccfg, tocContent).files
    for _, file in ipairs(files) do
      local fn = joinRelative(tocName, file.name)
      if not processFile(fn, dir) then
        local body = uiSource and require('pl.file').read(path.join(uiSource, fn))
        if body then
          fromDump[fn:lower()] = body
          print('copied ' .. fn .. ' from WOWLESS_UI_SOURCE (missing on the CDN)')
          processFile(fn, dir)
        else
          table.insert(unfetched, fn)
        end
      end
    end
  end
  local bindingsName, bindingsContent
  for _, suffix in ipairs(tocsuffixes) do
    bindingsName = path.join(dir, 'Bindings' .. suffix .. '.xml')
    bindingsContent = fetch(bindingsName)
    if bindingsContent then
      break
    end
  end
  if bindingsContent then
    save(bindingsName, bindingsContent)
  end
end

for db in pairs(dofile('runtime/' .. product .. '_dblist.lua')) do
  -- local patch (wow-ui-mockup): some db2s are not on the CDN for wowf 70888.
  local content = fetch(fdids[db:lower()])
  if not content then
    -- The CDN withholds some tables for wowf (SpellMisc, Item). wago.tools serves the same file by
    -- FileDataID for this exact build; it only fills a gap, and only DB2 bytes are accepted.
    local body = wago(fdids[db:lower()])
    if body and body:sub(1, 3) == 'WDC' then
      content = body
      print('fetched db2 ' .. db .. ' from wago.tools (missing on the CDN)')
    end
  end
  if content then
    save(path.join('db2', db .. '.db2'), content)
  else
    print('skipping missing db2 ' .. db)
  end
end

for line in processFile('Interface/ui-toc-list.txt'):gmatch('[^\r\n]+') do
  processTocDir(normalizePath(path.dirname(line)))
end
for line in processFile('Interface/ui-gen-addon-list.txt'):gmatch('[^\r\n]+') do
  if line:sub(-4) == '.toc' then
    processTocDir(normalizePath(path.dirname(line)))
  end
end
processFile('Interface/AddOns/Blizzard_SharedXML/UI.xsd')
for font in pairs(fonts) do
  local content = fetch(font)
  if content then
    save(font, content) -- lowercase path; wowless/modules/fontinstance.lua reads it there
  end
end

save('roothash.lua', require('tools.util').returntable(fetch:rootnamehashes()))
-- local addition (wow-ui-mockup): say which TOC-listed files are missing instead of dropping them silently.
for _, fn in ipairs(unfetched) do
  print('WARNING: missing on the CDN and not in WOWLESS_UI_SOURCE: ' .. fn)
end
