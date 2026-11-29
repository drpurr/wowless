local cursor = ...
-- local addition (wow-ui-mockup)
return function(factionID, level)
  local t = {}
  for row in cursor(factionID, level) do
    row.isAccountUnlock = false
    table.insert(t, row)
  end
  return t
end
