local units, cursor = ...
-- local addition (wow-ui-mockup). shortcut: nothing spent; one point per level from 10 (classic rule) for the first currency.
return function(_, treeID)
  local t = {}
  for currencyID in cursor(treeID) do
    local quantity = #t == 0 and math.max(0, units.player.level - 9) or 0
    table.insert(t, { traitCurrencyID = currencyID, quantity = quantity, maxQuantity = quantity, spent = 0, spentInTree = 0 })
  end
  return t
end
