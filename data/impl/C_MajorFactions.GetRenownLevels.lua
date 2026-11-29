local dataSql, milestonesCursor = ...
-- local addition (wow-ui-mockup): 1..maxLevel; reward levels are milestones, the last is the capstone.
return function(factionID)
  local _, _, maxLevel = dataSql(factionID)
  if not maxLevel then
    return {}
  end
  local milestones = {}
  for level in milestonesCursor(factionID) do
    milestones[level] = true
  end
  local t = {}
  for level = 1, maxLevel do
    table.insert(t, {
      factionID = factionID,
      level = level,
      locked = level > 1,
      isMilestone = milestones[level] or false,
      isCapstone = level == maxLevel,
    })
  end
  return t
end
