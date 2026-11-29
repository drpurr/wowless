local sql = ...
-- local addition (wow-ui-mockup)
return function(spell)
  local id = tonumber(spell)
  return id and sql(id) or nil
end
