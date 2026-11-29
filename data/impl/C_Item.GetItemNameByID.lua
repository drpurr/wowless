local sql = ...
-- local addition (wow-ui-mockup)
return function(item)
  local id = tonumber(item)
  local name = id and sql(id)
  return name ~= '' and name or nil
end
