local cursor = ...
-- local addition (wow-ui-mockup)
return function(_, nodeID)
  local t = {}
  for currencyID, amount in cursor(nodeID) do
    table.insert(t, { ID = currencyID, amount = amount })
  end
  return t
end
