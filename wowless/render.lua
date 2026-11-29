local function kidregions(r)
  return coroutine.wrap(function()
    for kid in r.regions:entries() do
      coroutine.yield(kid)
    end
  end)
end

local function frames2rects(hframes, product, screenWidth, screenHeight)
  local tt = require('resty.tsort').new()
  local function addPoints(r)
    for _, pt in pairs(r.points) do
      local relativeTo = pt[1]
      if relativeTo ~= nil and relativeTo ~= r then
        tt:add(relativeTo, r)
      end
    end
  end
  for frame in hframes:entries() do
    addPoints(frame)
    for r in kidregions(frame) do
      addPoints(r)
    end
  end
  local screen = {
    bottom = 0,
    left = 0,
    right = screenWidth,
    top = screenHeight,
  }
  local rects = {}
  local function p2c(r, p)
    local rt, rp, px, py = unpack(r.points[p])
    local pr = rt == nil and screen or assert(rects[rt], 'moo ' .. r:GetDebugName()) -- relies on tsort
    local x = (function()
      if rp == 'TOPLEFT' or rp == 'LEFT' or rp == 'BOTTOMLEFT' then
        return pr.left
      elseif rp == 'TOPRIGHT' or rp == 'RIGHT' or rp == 'BOTTOMRIGHT' then
        return pr.right
      else
        return pr.left and pr.right and (pr.left + pr.right) / 2 or nil
      end
    end)()
    local y = (function()
      if rp == 'TOPLEFT' or rp == 'TOP' or rp == 'TOPRIGHT' then
        return pr.top
      elseif rp == 'BOTTOMLEFT' or rp == 'BOTTOM' or rp == 'BOTTOMRIGHT' then
        return pr.bottom
      else
        return pr.top and pr.bottom and (pr.top + pr.bottom) / 2 or nil
      end
    end)()
    return x and x + px, y and y + py
  end
  for _, r in ipairs(assert(tt:sort())) do
    local points = {}
    for p in pairs(r.points) do
      local x, y = p2c(r, p)
      points[p] = { x = x, y = y }
    end
    local pts = {
      bottom = points.BOTTOMLEFT or points.BOTTOM or points.BOTTOMRIGHT,
      left = points.TOPLEFT or points.LEFT or points.BOTTOMLEFT,
      midx = points.TOP or points.CENTER or points.BOTTOM,
      midy = points.LEFT or points.CENTER or points.RIGHT,
      right = points.TOPRIGHT or points.RIGHT or points.BOTTOMRIGHT,
      top = points.TOPLEFT or points.TOP or points.TOPRIGHT,
    }
    local w, h = r:GetSize()
    rects[r] = {
      bottom = pts.bottom and pts.bottom.y
        or pts.top and pts.top.y and pts.top.y - h
        or pts.midy and pts.midy.y and pts.midy.y - h / 2,
      left = pts.left and pts.left.x
        or pts.right and pts.right.x and pts.right.x - w
        or pts.midx and pts.midx.x and pts.midx.x - w / 2,
      right = pts.right and pts.right.x
        or pts.left and pts.left.x and pts.left.x + w
        or pts.midx and pts.midx.x and pts.midx.x + w / 2,
      top = pts.top and pts.top.y
        or pts.bottom and pts.bottom.y and pts.bottom.y + h
        or pts.midy and pts.midy.y and pts.midy.y + h / 2,
    }
  end
  local frames = {}
  for frame in hframes:entries() do
    local regions = {}
    for r in kidregions(frame) do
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
            local t = r:IsObjectType('Texture') and r or nil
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
