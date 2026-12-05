local function frames2rects(hframes, product, screenWidth, screenHeight, visibleOnly, root)
  -- local addition (wow-ui-mockup): filter by object identity, preserving dump order and ancestry.
  if root then
    local selected = require('wowless.hlist')()
    for frame in hframes:entries() do
      local ancestor = frame
      while ancestor and ancestor ~= root do
        ancestor = ancestor:GetParent()
      end
      if ancestor then
        selected:insert(frame)
      end
    end
    hframes = selected
  end
  -- local change (wow-ui-mockup): use the region module's absolute rect (it handles scale and
  -- text-sized FontStrings) instead of re-deriving rects from anchor points here.
  local rects = {}
  -- local addition (wow-ui-mockup): a Line's endpoints in absolute units.
  local function linePoint(r, lp)
    local rel = lp and lp.relativeTo
    if not rel then
      return nil
    end
    local l, b, w, h = rel:GetScaledRect()
    if not l then
      return nil
    end
    local p, s = lp.point, r:GetEffectiveScale()
    local x = p:find('LEFT') and l or p:find('RIGHT') and l + w or l + w / 2
    local y = p:find('TOP') and b + h or p:find('BOTTOM') and b or b + h / 2
    return x + lp.x * s, y + lp.y * s
  end
  local lines = {}
  for frame in hframes:entries() do
    for r in frame.regions:entries() do
      -- local addition (wow-ui-mockup): the snapshot dump only emits visible regions.
      if not visibleOnly or r:IsVisible() then
        if r:IsObjectType('Line') then
          local x1, y1 = linePoint(r, r.lineStart)
          local x2, y2 = linePoint(r, r.lineEnd)
          if x1 and x2 then
            local t = (r.thickness or 1) * r:GetEffectiveScale() / 2
            lines[r] = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, thickness = t * 2 }
            rects[r] = {
              bottom = math.min(y1, y2) - t,
              left = math.min(x1, x2) - t,
              right = math.max(x1, x2) + t,
              top = math.max(y1, y2) + t,
            }
          end
        else
          local left, bottom, width, height = r:GetScaledRect()
          if left then
            rects[r] = { bottom = bottom, left = left, right = left + width, top = bottom + height }
          end
        end
      end
    end
  end
  -- local addition (wow-ui-mockup): a StatusBar's fill texture covers only (value - min) / (max - min) of the bar
  local fills = {}
  for frame in hframes:entries() do
    local bar = frame:IsObjectType('StatusBar') and frame.statusBarTexture
    local rect = bar and rects[bar]
    if rect then
      local lo, hi = frame.min or 0, frame.max or 1
      local f = hi > lo and math.max(0, math.min(1, ((frame.value or 0) - lo) / (hi - lo))) or 0
      local vertical, reverse = frame.orientation == 'VERTICAL', frame.reverseFill
      if vertical then
        local h = (rect.top - rect.bottom) * f
        if reverse then
          rect.bottom = rect.top - h
        else
          rect.top = rect.bottom + h
        end
      else
        local w = (rect.right - rect.left) * f
        if reverse then
          rect.left = rect.right - w
        else
          rect.right = rect.left + w
        end
      end
      fills[bar] = { f = f, vertical = vertical, reverse = reverse }
    end
  end
  local frames = {}
  for frame in hframes:entries() do
    local regions = {}
    for r in frame.regions:entries() do
      local rect = rects[r]
      if rect and next(rect) and r:IsVisible() then
        local content = {
          string = r:IsObjectType('FontString') and r:GetText() or nil,
          -- local addition (wow-ui-mockup): what a compositor needs to draw the string.
          font = r:IsObjectType('FontString') and r:GetText() and (function()
            -- Button text takes unset values from the button's font object for its state.
            local function src(key)
              if r[key] == nil and frame:IsObjectType('Button') and frame:GetFontString() == r then
                local fo = not frame:IsEnabled() and frame:GetDisabledFontObject() or frame:GetNormalFontObject()
                return fo or r
              end
              return r
            end
            local file, height, flags = src('fontState'):GetFont()
            local red, green, blue, alpha = src('textColor'):GetTextColor()
            local sx, sy = src('shadowOffset'):GetShadowOffset()
            local sr, sg, sb, sa = src('shadowColor'):GetShadowColor()
            return {
              alpha = r:GetAlpha() * frame:GetEffectiveAlpha(),
              color = { alpha = alpha, blue = blue, green = green, red = red },
              drawLayer = (r:GetDrawLayer()),
              file = file,
              flags = flags,
              height = height,
              justifyH = r:GetJustifyH(),
              points = (function() -- text-sized strings have degenerate rects; the anchor places them
                local t = {}
                for i = 1, r:GetNumPoints() do
                  table.insert(t, (r:GetPoint(i)))
                end
                return t
              end)(),
              justifyV = r:GetJustifyV(),
              scale = r:GetEffectiveScale(),
              shadow = { alpha = sa, blue = sb, green = sg, red = sr, x = sx, y = sy },
              wordWrap = r:CanWordWrap(),
            }
          end)() or nil,
          texture = (function()
            local t = (r:IsObjectType('Texture') or r:IsObjectType('Line')) and r or nil
            return t
              and (function()
                local drawLayer, drawSubLayer = t:GetDrawLayer()
                return {
                  alpha = t:GetAlpha() * frame:GetEffectiveAlpha(),
                  blendMode = t:GetBlendMode(),
                  color = t.colorTextureR and {
                    alpha = t.colorTextureA,
                    blue = t.colorTextureB,
                    green = t.colorTextureG,
                    red = t.colorTextureR,
                  },
                  coords = (function()
                    local tlx, tly, blx, bly, trx, try, brx, bry = t:GetTexCoord()
                    return {
                      blx = blx,
                      bly = bly,
                      brx = brx,
                      bry = bry,
                      tlx = tlx,
                      tly = tly,
                      trx = trx,
                      try = try,
                    }
                  end)(),
                  desaturation = t.desaturation, -- local addition (wow-ui-mockup)
                  drawLayer = drawLayer,
                  drawSubLayer = drawSubLayer,
                  horizTile = t:GetHorizTile(),
                  maskPath = t.maskName,
                  path = t:GetTexture(),
                  rotation = t.rotation, -- local addition (wow-ui-mockup), radians
                  line = lines[t], -- local addition (wow-ui-mockup): Line endpoints
                  fill = fills[t], -- local addition (wow-ui-mockup): StatusBar fill fraction (texcoords follow)
                  scale = t:GetEffectiveScale(),
                  vertexColor = t.vertexColorR and {
                    blue = t.vertexColorB,
                    green = t.vertexColorG,
                    red = t.vertexColorR,
                  },
                  vertTile = t:GetVertTile(),
                }
              end)()
          end)(),
        }
        if next(content) then
          table.insert(regions, {
            content = content,
            name = r:GetDebugName(),
            rect = rect,
          })
        end
      end
    end
    if next(regions) then
      table.insert(frames, {
        name = frame:GetDebugName(),
        -- local addition (wow-ui-mockup): HIGHLIGHT layer shows.
        highlight = (frame.mockHovered or frame.highlightLocked) or nil,
        clip = (function() -- local addition (wow-ui-mockup): intersection of ancestors' clipChildren rects
          local box
          local p = frame:GetParent()
          while p do
            if p.clipsChildren then
              local l, b, w, h = p:GetScaledRect()
              if l then
                local r = { left = l, bottom = b, right = l + w, top = b + h }
                box = box
                    and {
                      left = math.max(box.left, r.left),
                      bottom = math.max(box.bottom, r.bottom),
                      right = math.min(box.right, r.right),
                      top = math.min(box.top, r.top),
                    }
                  or r
              end
            end
            p = p:GetParent()
          end
          return box
        end)(),
        ancestors = (function() -- local addition (wow-ui-mockup): frames without regions are not dumped
          local t, p = {}, frame:GetParent()
          while p do
            table.insert(t, p:GetDebugName())
            p = p:GetParent()
          end
          return t
        end)(),
        regions = regions,
        strata = frame:GetFrameStrata(),
        strataLevel = frame:GetFrameLevel(),
      })
    end
  end
  return {
    frames = frames,
    product = product,
    screenHeight = screenHeight,
    screenWidth = screenWidth,
  }
end

return {
  frames2rects = frames2rects,
}
