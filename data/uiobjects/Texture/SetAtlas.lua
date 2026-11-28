local atlas, sql = ...
return function(self, name, useAtlasSize)
  if name == nil then
    -- TODO error here instead of silently ignoring
    return
  end
  local n, h, w, fdid, bottom, flags, left, right, top, oh, ow = sql(name)
  atlas.SetAtlas(self, n, h, w, fdid, bottom, flags, left, right, top)
  -- local addition (wow-ui-mockup): honour useAtlasSize like the client does.
  if useAtlasSize and h then
    self:SetSize(ow and ow ~= 0 and ow or right - left, oh and oh ~= 0 and oh or bottom - top)
  end
end
