local sql = ...
-- local addition (wow-ui-mockup)
return function(spell)
  local id = tonumber(spell)
  local icon = id and sql(id)
  if icon then
    return icon, icon, nil
  end
end
