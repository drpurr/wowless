local datalua, talents, units, sql = ...
return function(configID)
  -- local addition (wow-ui-mockup): system-tree configs from GetConfigIDByTreeID (2000000 + treeID)
  if type(configID) == 'number' and configID > 2000000 then
    return {
      ID = configID,
      type = datalua.globals.Enum.TraitConfigType.Generic,
      name = '',
      treeIDs = { configID - 2000000 },
      usesSharedActionBars = false,
    }
  end
  if configID ~= talents.activeConfigID then
    return
  end
  local player = units.player
  local treeId, specName = sql(player.spec)
  assert(treeId, 'TraitTree lookup failed for spec ' .. player.spec)
  assert(specName, 'SpecName lookup failed for spec ' .. player.spec)

  return {
    ID = configID,
    type = datalua.globals.Enum.TraitConfigType.Combat,
    name = specName,
    treeIDs = { treeId },
    usesSharedActionBars = false,
  }
end
