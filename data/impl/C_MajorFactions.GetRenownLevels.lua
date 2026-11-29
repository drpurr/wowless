local dataSql, milestonesCursor = ...
-- local addition (wow-ui-mockup): Forever's Legacy track lists only the levels that grant a reward
-- (in game: cards 15 / 25 / 40 / 55 only), each a milestone; the last is the capstone.
return function(factionID)
  local _, _, maxLevel = dataSql(factionID)
  if not maxLevel then
    return {}
  end
  local levels = {}
  for level in milestonesCursor(factionID) do
    table.insert(levels, level)
  end
  table.sort(levels)
  local t = {}
  for _, level in ipairs(levels) do
    table.insert(t, {
      factionID = factionID,
      level = level,
      locked = level > 1,
      isMilestone = true,
      isCapstone = level == maxLevel,
    })
  end
  return t
end
