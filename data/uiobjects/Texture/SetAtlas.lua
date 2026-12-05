local atlas, sql = ...
return function(self, name, useAtlasSize)
  if name == nil then
    -- TODO error here instead of silently ignoring
    return
  end
  atlas.SetAtlas(self, useAtlasSize, sql(name))
end
