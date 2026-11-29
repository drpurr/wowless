-- local addition (wow-ui-mockup). shortcut: fresh character, nothing spent in any group.
return function(_, groupIDs)
  local t = {}
  for _, groupID in ipairs(groupIDs or {}) do
    table.insert(t, { traitNodeGroupID = groupID, currencyInfos = {} })
  end
  return t
end
