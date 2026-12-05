local band = require('bit').band

return function(env)
  local function GetAtlasInfo(
    elementName,
    atlasHeight,
    atlasWidth,
    fileDataID,
    committedBottom,
    committedFlags,
    committedLeft,
    committedRight,
    committedTop,
    overrideHeight,
    overrideWidth,
    memberCanvas
  )
    -- local change (wow-ui-mockup): members on canvas 2 are 2x art, half size in UI units.
    local div = memberCanvas == 2 and 2 or 1
    if atlasHeight then
      return {
        bottomTexCoord = committedBottom / atlasHeight,
        elementName = elementName,
        file = fileDataID,
        height = overrideHeight ~= 0 and overrideHeight or (committedBottom - committedTop) / div,
        leftTexCoord = committedLeft / atlasWidth,
        rawSize = env.mixin({ x = 0, y = 0 }, 'Vector2DMixin'), -- TODO implement
        rightTexCoord = committedRight / atlasWidth,
        tilesHorizontally = band(committedFlags, 0x4) ~= 0,
        tilesVertically = band(committedFlags, 0x2) ~= 0,
        topTexCoord = committedTop / atlasHeight,
        width = overrideWidth ~= 0 and overrideWidth or (committedRight - committedLeft) / div,
      }
    end
  end

  local function SetAtlas(
    t,
    useAtlasSize,
    elementName,
    atlasHeight,
    atlasWidth,
    fileDataID,
    committedBottom,
    committedFlags,
    committedLeft,
    committedRight,
    committedTop,
    overrideHeight,
    overrideWidth,
    uiCanvasID
  )
    if atlasHeight then
      t:SetTexture(fileDataID)
      t:SetHorizTile(band(committedFlags, 0x4) ~= 0)
      t:SetVertTile(band(committedFlags, 0x2) ~= 0)
      t.atlasRect = nil
      t:SetTexCoord(
        committedLeft / atlasWidth,
        committedRight / atlasWidth,
        committedTop / atlasHeight,
        committedBottom / atlasHeight
      )
      t.atlas = elementName
      -- local addition (wow-ui-mockup): later SetTexCoord calls are relative to this rect, as in the client.
      t.atlasRect = { committedLeft / atlasWidth, committedRight / atlasWidth, committedTop / atlasHeight, committedBottom / atlasHeight }
      -- local addition (wow-ui-mockup): honour useAtlasSize like the client does.
      if useAtlasSize then
        local div = uiCanvasID == 2 and 2 or 1 -- canvas 2 members are 2x art
        t:SetSize(
          overrideWidth and overrideWidth ~= 0 and overrideWidth or (committedRight - committedLeft) / div,
          overrideHeight and overrideHeight ~= 0 and overrideHeight or (committedBottom - committedTop) / div
        )
      end
    end
  end

  return {
    GetAtlasInfo = GetAtlasInfo,
    SetAtlas = SetAtlas,
  }
end
