local atlas, sql = ...
return function(self, name, useAtlasSize)
  if name == nil then
    -- TODO error here instead of silently ignoring
    return
  end
  local n, h, w, fdid, bottom, flags, left, right, top, oh, ow, canvas = sql(name)
  atlas.SetAtlas(self, n, h, w, fdid, bottom, flags, left, right, top)
  -- local addition (wow-ui-mockup): honour useAtlasSize like the client does.
  if useAtlasSize and h then
    local div = canvas == 2 and 2 or 1 -- canvas 2 members are 2x art
    self:SetSize(ow and ow ~= 0 and ow or (right - left) / div, oh and oh ~= 0 and oh or (bottom - top) / div)
  end
end
