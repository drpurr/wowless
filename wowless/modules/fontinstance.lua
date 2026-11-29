return function(dirty, loadercfg)
  local function GetFontObject(fi)
    return fi.fontObject
  end

  local function SetFontObject(fi, obj)
    local p = obj
    while p do
      if fi == p then
        error(fi.name .. ':SetFontObject(): Can\'t create a font object loop', 0)
      end
      p = p.fontObject
    end
    fi.fontObject = obj
    if fi.anchoredBy then
      dirty.SetDirty(fi)
    end
  end

  -- local addition (wow-ui-mockup): font, colour and shadow state. A value set on
  -- the instance wins; otherwise it comes from the font object chain, as in game.
  local function lookup(fi, key)
    local p = fi
    while p do
      if p[key] ~= nil then
        return p[key]
      end
      p = p.fontObject
    end
  end

  -- local addition (wow-ui-mockup): text measurement from the game's TTF advance widths
  -- (cmap format 4 + hmtx; no kerning). Fonts are saved lowercase under the extracts dir by tools/fetch.lua.
  local fonts = {}

  local function u16(s, o)
    local a, b = s:byte(o + 1, o + 2)
    return a * 256 + b
  end

  local function u32(s, o)
    return u16(s, o) * 65536 + u16(s, o + 2)
  end

  local function loadFont(file)
    local key = file:gsub('\\', '/'):lower()
    if fonts[key] ~= nil then
      return fonts[key]
    end
    fonts[key] = false
    local f = loadercfg.rootDir and io.open(loadercfg.rootDir .. '/' .. key, 'rb')
    if not f then
      return false
    end
    local s = f:read('*a')
    f:close()
    local tables = {}
    for i = 0, u16(s, 4) - 1 do
      local r = 12 + i * 16
      tables[s:sub(r + 1, r + 4)] = u32(s, r + 8)
    end
    local head, hhea, hmtx, cmap = tables.head, tables.hhea, tables.hmtx, tables.cmap
    if not (head and hhea and hmtx and cmap) then
      return false
    end
    local sub
    for i = 0, u16(s, cmap + 2) - 1 do
      local r = cmap + 4 + i * 8
      local o = cmap + u32(s, r + 4)
      if u16(s, o) == 4 and (u16(s, r) == 3 or u16(s, r) == 0) then
        sub = o
        break
      end
    end
    if not sub then
      return false
    end
    local nmetrics = u16(s, hhea + 34)
    local segs = u16(s, sub + 6) / 2
    local ends, starts = sub + 14, sub + 16 + segs * 2
    local deltas, ranges = starts + segs * 2, starts + segs * 4
    local function glyph(c)
      for i = 0, segs - 1 do
        if u16(s, ends + i * 2) >= c then
          local start = u16(s, starts + i * 2)
          if start > c then
            return 0
          end
          local delta, range = u16(s, deltas + i * 2), u16(s, ranges + i * 2)
          if range == 0 then
            return (c + delta) % 65536
          end
          local g = u16(s, ranges + i * 2 + range + (c - start) * 2)
          return g ~= 0 and (g + delta) % 65536 or 0
        end
      end
      return 0
    end
    local cache = {}
    local font = {
      em = u16(s, head + 18),
      advance = function(c)
        local a = cache[c]
        if not a then
          local g = math.min(glyph(c), nmetrics - 1)
          a = u16(s, hmtx + g * 4)
          cache[c] = a
        end
        return a
      end,
    }
    fonts[key] = font
    return font
  end

  -- Width of the widest line and the line count, in the units of `height`. Colour codes are skipped;
  -- shortcut: |T textures count as one em, no kerning, no word wrap.
  local function measureText(text, file, height)
    local font = file and file ~= '' and loadFont(file)
    text = text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):gsub('|n', '\n'):gsub('|T.-|t', '\1'):gsub('|A.-|a', '\1'):gsub('||', '|')
    local widest, lines = 0, 0
    for line in (text .. '\n'):gmatch('([^\n]*)\n') do
      lines = lines + 1
      local w = 0
      for ch in line:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
        local c = ch:byte(1)
        if #ch > 1 then -- UTF-8
          c = c % (2 ^ (7 - #ch))
          for i = 2, #ch do
            c = c * 64 + ch:byte(i) % 64
          end
        end
        if ch == '\1' then
          w = w + height
        elseif font then
          w = w + font.advance(c) * height / font.em
        else
          w = w + height * 0.5 -- no font file: rough average advance
        end
      end
      widest = math.max(widest, w)
    end
    return widest, lines
  end

  local function GetFont(fi)
    local font = lookup(fi, 'fontState')
    if font then
      return font[1], font[2], font[3]
    end
    return '', 12, ''
  end

  local function SetFont(fi, file, height, flags)
    fi.fontState = { file, height, flags or '' }
    if fi.anchoredBy then
      dirty.SetDirty(fi)
    end
    return true
  end

  -- (width, height) of a FontString's text in its own font; nil when it has no text.
  local function Measure(fi)
    if not fi.text or fi.text == '' then
      return nil
    end
    local file, height = GetFont(fi)
    local w, lines = measureText(fi.text, file, height)
    return w, lines * height + (lines - 1) * (fi.spacing or 0)
  end

  local function GetTextColor(fi)
    local c = lookup(fi, 'textColor') or { 1, 1, 1, 1 }
    return c[1], c[2], c[3], c[4]
  end

  local function SetTextColor(fi, r, g, b, a)
    fi.textColor = { r, g, b, a or 1 }
  end

  local function GetShadowColor(fi)
    local c = lookup(fi, 'shadowColor') or { 0, 0, 0, 0 }
    return c[1], c[2], c[3], c[4]
  end

  local function SetShadowColor(fi, r, g, b, a)
    fi.shadowColor = { r, g, b, a or 1 }
  end

  local function GetShadowOffset(fi)
    local o = lookup(fi, 'shadowOffset') or { 0, 0 }
    return o[1], o[2]
  end

  local function SetShadowOffset(fi, x, y)
    fi.shadowOffset = { x, y }
  end

  return {
    GetFont = GetFont,
    GetFontObject = GetFontObject,
    GetShadowColor = GetShadowColor,
    GetShadowOffset = GetShadowOffset,
    GetTextColor = GetTextColor,
    Measure = Measure,
    SetFont = SetFont,
    SetFontObject = SetFontObject,
    SetShadowColor = SetShadowColor,
    SetShadowOffset = SetShadowOffset,
    SetTextColor = SetTextColor,
  }
end
