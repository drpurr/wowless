local sql = ...
-- local addition (wow-ui-mockup)
return function(item)
  local id = tonumber(item)
  if id then
    local _, icon = sql(id)
    return icon
  end
end
