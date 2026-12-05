local atlas, sql = ...
-- local addition (wow-ui-mockup): Texture/SetAtlas with a query that prefers Forever's art set.
return function(self, name, useAtlasSize)
  if name == nil then
    -- TODO error here instead of silently ignoring
    return
  end
  atlas.SetAtlas(self, useAtlasSize, sql(name))
end
