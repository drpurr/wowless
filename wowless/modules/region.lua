return function(dirty, fontinstance, system, visibility)
  local IsVisible = visibility.IsVisible
  local SetDirty = dirty.SetDirty

  local screen = {
    bottom = 0,
    left = 0,
    right = system.GetScreenWidth(),
    top = system.GetScreenHeight(),
  }

  local pxf = {
    BOTTOMLEFT = 'left',
    BOTTOMRIGHT = 'right',
    LEFT = 'left',
    RIGHT = 'right',
    TOPLEFT = 'left',
    TOPRIGHT = 'right',
  }

  local pyf = {
    BOTTOM = 'bottom',
    BOTTOMLEFT = 'bottom',
    BOTTOMRIGHT = 'bottom',
    TOP = 'top',
    TOPLEFT = 'top',
    TOPRIGHT = 'top',
  }

  -- local change (wow-ui-mockup): rects are absolute (screen units); offsets and sizes are in the
  -- region's own space, so they scale by its effective scale. Getters convert back, as the client does.
  local function resolvex(p, s)
    if p then
      local rt, rp, x, _ = unpack(p)
      rt = rt or screen
      local f = pxf[rp]
      return (f and rt[f] or (rt.left + rt.right) / 2) + x * s
    end
  end

  local function resolvey(p, s)
    if p then
      local rt, rp, _, y = unpack(p)
      rt = rt or screen
      local f = pyf[rp]
      return (f and rt[f] or (rt.top + rt.bottom) / 2) + y * s
    end
  end

  local validate

  local function validated(p)
    return p and (not p[1] or validate(p[1])) and p
  end

  function validate(r)
    if r.dirty then
      r.dirty = false
      local p = r.points
      local s = r:GetEffectiveScale()
      local by = resolvey(validated(p.BOTTOMLEFT) or validated(p.BOTTOM) or validated(p.BOTTOMRIGHT), s)
      local lx = resolvex(validated(p.TOPLEFT) or validated(p.LEFT) or validated(p.BOTTOMLEFT), s)
      local rx = resolvex(validated(p.TOPRIGHT) or validated(p.RIGHT) or validated(p.BOTTOMRIGHT), s)
      local ty = resolvey(validated(p.TOPLEFT) or validated(p.TOP) or validated(p.TOPRIGHT), s)
      local mx = resolvex(validated(p.TOP) or validated(p.CENTER) or validated(p.BOTTOM), s)
      local my = resolvey(validated(p.LEFT) or validated(p.CENTER) or validated(p.RIGHT), s)
      local w = (r.width ~= 0 and r.width * s) or (mx and rx and (rx - mx) * 2) or (mx and lx and (mx - lx) * 2)
      local h = (r.height ~= 0 and r.height * s) or (my and ty and (ty - my) * 2) or (my and by and (my - by) * 2)
      -- local addition (wow-ui-mockup): an unsized FontString (1x1 default) takes its text's size.
      if r.type == 'fontstring' then
        local tw, th = fontinstance.Measure(r)
        if r.width <= 1 then
          w = (tw or 0) * s
        end
        if r.height <= 1 then
          h = (th or 0) * s
        end
      end
      local bb = by or (ty and h and ty - h) or (my and h and my - h / 2)
      local ll = lx or (rx and w and rx - w) or (mx and w and mx - w / 2)
      local rr = rx or (lx and w and lx + w) or (mx and w and mx + w / 2)
      local tt = ty or (by and h and by + h) or (my and h and my + h / 2)
      if bb and ll and rr and tt then
        r.bottom = bb
        r.left = ll
        r.right = rr
        r.top = tt
        r.valid = true
      else
        r.bottom = nil
        r.left = nil
        r.right = nil
        r.top = nil
        r.valid = false
      end
    end
    return r.valid
  end

  local function GetBottom(r)
    if validate(r) then
      return r.bottom / r:GetEffectiveScale()
    end
  end

  local function GetCenter(r)
    if validate(r) then
      local s = r:GetEffectiveScale()
      return (r.left + r.right) / 2 / s, (r.bottom + r.top) / 2 / s
    end
  end

  local function GetHeight(r, ignoreRect)
    if ignoreRect or not validate(r) then
      return r.height
    else
      return (r.top - r.bottom) / r:GetEffectiveScale()
    end
  end

  local function GetLeft(r)
    if validate(r) then
      return r.left / r:GetEffectiveScale()
    end
  end

  local function GetRect(r)
    if validate(r) then
      local s = r:GetEffectiveScale()
      return r.left / s, r.bottom / s, (r.right - r.left) / s, (r.top - r.bottom) / s
    end
  end

  local function GetRight(r)
    if validate(r) then
      return r.right / r:GetEffectiveScale()
    end
  end

  local function GetScaledRect(r)
    if validate(r) then
      return r.left, r.bottom, r.right - r.left, r.top - r.bottom
    end
  end

  local function GetSize(r, ignoreRect)
    if ignoreRect or not validate(r) then
      return r.width, r.height
    else
      local s = r:GetEffectiveScale()
      return (r.right - r.left) / s, (r.top - r.bottom) / s
    end
  end

  local function GetTop(r)
    if validate(r) then
      return r.top / r:GetEffectiveScale()
    end
  end

  local function GetWidth(r, ignoreRect)
    if ignoreRect or not validate(r) then
      return r.width
    else
      return (r.right - r.left) / r:GetEffectiveScale()
    end
  end

  local function IsCollapsed(r)
    return r.collapsesLayout and not IsVisible(r)
  end

  local function IsRectValid(r)
    -- local change (wow-ui-mockup): the client lays out every frame before it draws, so by the time
    -- addon code asks, the rect exists; wowless computes it on demand instead.
    return validate(r)
  end

  local function SetHeight(r, h)
    if h ~= r.height then
      r.height = r.type == 'fontstring' and h == 0 and 1 or h
      SetDirty(r)
    end
  end

  local function SetSize(r, w, h)
    if w ~= r.width or h ~= r.height then
      r.width = r.type == 'fontstring' and w == 0 and 1 or w
      r.height = r.type == 'fontstring' and h == 0 and 1 or h
      SetDirty(r)
    end
  end

  local function SetWidth(r, w)
    if w ~= r.width then
      r.width = r.type == 'fontstring' and w == 0 and 1 or w
      SetDirty(r)
    end
  end

  return {
    GetBottom = GetBottom,
    GetCenter = GetCenter,
    GetHeight = GetHeight,
    GetLeft = GetLeft,
    GetRect = GetRect,
    GetRight = GetRight,
    GetScaledRect = GetScaledRect,
    GetSize = GetSize,
    GetTop = GetTop,
    GetWidth = GetWidth,
    IsCollapsed = IsCollapsed,
    IsRectValid = IsRectValid,
    SetHeight = SetHeight,
    SetSize = SetSize,
    SetWidth = SetWidth,
  }
end
