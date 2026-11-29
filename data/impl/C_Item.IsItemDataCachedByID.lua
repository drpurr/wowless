local sql = ...
-- local addition (wow-ui-mockup): everything in the item tables is "cached" offline
return function(item)
  local id = tonumber(item)
  return id ~= nil and (sql(id)) ~= nil
end
