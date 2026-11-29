return function()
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

  local function GetFont(fi)
    local font = lookup(fi, 'fontState')
    if font then
      return font[1], font[2], font[3]
    end
    return '', 12, ''
  end

  local function SetFont(fi, file, height, flags)
    fi.fontState = { file, height, flags or '' }
    return true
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
    SetFont = SetFont,
    SetFontObject = SetFontObject,
    SetShadowColor = SetShadowColor,
    SetShadowOffset = SetShadowOffset,
    SetTextColor = SetTextColor,
  }
end
