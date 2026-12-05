local sqlite = require('wowless.sqlite')
local sqlquote = require('tools.sqlite3ext').quote

local function factory(theProduct)
  local defs = dofile('runtime/' .. theProduct .. '_dbdefs.lua')
  local dblist = dofile('runtime/' .. theProduct .. '_dblist.lua')

  local function create(filename)
    local dbinit = { 'BEGIN' }
    for k, v in pairs(defs) do
      local fieldnames = {}
      local hasid = false
      for _, f in ipairs(v) do
        table.insert(fieldnames, f.name)
        hasid = hasid or f.id
      end
      table.insert(dbinit, ('CREATE TABLE %s ("%s")'):format(k, table.concat(fieldnames, '","')))
      if hasid then
        table.insert(dbinit, ('CREATE INDEX %sIndexID ON %s (ID)'):format(k, k))
      end
      for i, index in ipairs(dblist[k]) do
        table.insert(dbinit, ('CREATE INDEX %sIndex%d ON %s (%s)'):format(k, i, k, index))
      end
    end
    table.insert(dbinit, 'COMMIT')
    table.insert(dbinit, '')
    local db = filename and sqlite.open(filename) or sqlite.open_memory()
    if db:exec(table.concat(dbinit, ';\n')) ~= sqlite.OK then
      error('sqlite failure: ' .. db:errmsg() .. '\n' .. table.concat(dbinit, ';\n'))
    end
    return db
  end

  -- local addition (wow-ui-mockup): CSV fallback for db2s tools/db2.lua cannot parse (offset-map tables such as
  -- ItemSparse). db2csv/<product>/<Table>.csv or extracts/<product>/db2/<Table>.csv in the build dir (e.g. from wago.tools) is read by column name; columns the CSV
  -- lacks stay NULL.
  local function csvRows(text)
    local rows, row, field, i, n, quoted = {}, {}, {}, 1, #text, false
    while i <= n do
      local c = text:sub(i, i)
      if quoted then
        if c == '"' and text:sub(i + 1, i + 1) == '"' then
          table.insert(field, '"')
          i = i + 1
        elseif c == '"' then
          quoted = false
        else
          table.insert(field, c)
        end
      elseif c == '"' then
        quoted = true
      elseif c == ',' then
        table.insert(row, table.concat(field))
        field = {}
      elseif c == '\n' then
        table.insert(row, (table.concat(field):gsub('\r$', '')))
        table.insert(rows, row)
        row, field = {}, {}
      else
        table.insert(field, c)
      end
      i = i + 1
    end
    if #field > 0 or #row > 0 then
      table.insert(row, table.concat(field))
      table.insert(rows, row)
    end
    return rows
  end

  local function csvInserts(k, v, text, dbinit)
    local rows = csvRows(text)
    local index = {}
    for i, name in ipairs(rows[1] or {}) do
      index[name] = i
    end
    for r = 2, #rows do
      local row, values = rows[r], {}
      for _, f in ipairs(v) do
        local cell = index[f.name] and row[index[f.name]]
        if cell == nil or cell == '' and f.type ~= 'string' and f.type ~= 'locstring' then
          table.insert(values, 'NULL')
        elseif f.type == 'string' or f.type == 'locstring' then
          table.insert(values, '\'' .. sqlquote(cell) .. '\'')
        else
          table.insert(values, tostring(tonumber(cell) or 'NULL'))
        end
      end
      table.insert(dbinit, ('INSERT INTO %s VALUES (%s)'):format(k, table.concat(values, ',')))
    end
  end

  local function populate(db)
    local dbinit = { 'BEGIN' }
    for k, v in pairs(defs) do
      local success, msg = pcall(function()
        local data = require('pl.file').read(('extracts/%s/db2/%s.db2'):format(theProduct, k))
        if not data then -- local patch (wow-ui-mockup): leave the table empty when fetch skipped its db2
          return
        end
        for row in require('tools.db2').rows(data, v) do
          local values = {}
          for fk in ipairs(v) do
            local value = row[fk]
            local ty = type(value)
            if ty == 'nil' then
              value = 'NULL'
            elseif ty == 'string' then
              value = '\'' .. sqlquote(value) .. '\''
            elseif ty == 'number' then
              value = tostring(value)
            else
              error('unexpected value of type ' .. ty .. ' on field ' .. fk .. ' of table ' .. k)
            end
            table.insert(values, value)
          end
          table.insert(dbinit, ('INSERT INTO %s VALUES (%s)'):format(k, table.concat(values, ',')))
        end
      end)
      if not success then
        -- local change (wow-ui-mockup): db2csv/ survives re-extraction, which clears extracts/.
        local readFile = require('pl.file').read
        local csv = readFile(('db2csv/%s/%s.csv'):format(theProduct, k))
          or readFile(('extracts/%s/db2/%s.csv'):format(theProduct, k))
        if not csv then
          error('failed to populate ' .. k .. ': ' .. msg)
        end
        print(('%s: db2 not parseable (%s); using %s.csv'):format(k, msg:match('[^\n]*'), k))
        csvInserts(k, v, csv, dbinit)
      end
    end
    table.insert(dbinit, 'COMMIT')
    table.insert(dbinit, '')
    if db:exec(table.concat(dbinit, ';\n')) ~= sqlite.OK then
      error('sqlite failure: ' .. db:errmsg())
    end
  end

  return create, populate
end

local args = (function()
  local parser = require('argparse')()
  parser:argument('product', 'product to fetch')
  parser:flag('-f --full', 'also include data')
  return parser:parse()
end)()

local filebase = args.full and 'data' or 'schema'
local filename = ('%s_%s.sqlite3'):format(args.product, filebase)

-- local change (wow-ui-mockup): build into a temp file so a failed populate keeps the previous database.
local tmpname = filename .. '.tmp'
require('pl.file').delete(tmpname)
local create, populate = factory(args.product)
local db = create(tmpname)
if args.full then
  populate(db)
end
db:close()
assert(os.rename(tmpname, filename))
