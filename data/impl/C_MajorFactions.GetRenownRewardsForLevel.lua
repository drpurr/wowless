local cursor = ...
-- local addition (wow-ui-mockup). Empty strings and 0 IDs become nil, as in the client: a reward's own name
-- or icon wins over its item's, so an empty name must not reach Lua as ''.
return function(factionID, level)
  local t = {}
  for row in cursor(factionID, level) do
    for k, v in pairs(row) do
      if (v == '' or v == 0) and k ~= 'uiOrder' and k ~= 'renownRewardID' then
        row[k] = nil
      end
    end
    row.isAccountUnlock = false
    table.insert(t, row)
  end
  return t
end
