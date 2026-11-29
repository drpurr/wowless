local cursor = ...
-- local addition (wow-ui-mockup): Forever's per-tree talent groups (e.g. Arms / Fury / Protection).
return function(treeID)
  local t = {}
  for groupID, name, icon, orderIndex, skillLineID in cursor(treeID) do
    table.insert(t, {
      groupID = groupID,
      displayName = name,
      icon = icon,
      orderIndex = orderIndex,
      skillLineID = skillLineID,
      treeID = treeID,
    })
  end
  return t
end
