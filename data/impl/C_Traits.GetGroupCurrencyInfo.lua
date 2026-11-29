-- local addition (wow-ui-mockup). shortcut: fresh character, nothing spent in any group.
return function(_, groupIDs)
  local t = {}
  for _, groupID in ipairs(groupIDs or {}) do
    table.insert(t, {
      traitNodeGroupID = groupID,
      currencyInfos = { { traitCurrencyID = 0, quantity = 0, maxQuantity = 0, spent = 0, spentInTree = 0 } },
    })
  end
  return t
end
