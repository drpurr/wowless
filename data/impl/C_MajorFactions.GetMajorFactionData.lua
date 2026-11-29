local sql = ...
-- local addition (wow-ui-mockup). shortcut: renown 1, nothing earned; a mockup profile overrides the level.
return function(factionID)
  local name, description, maxLevel = sql(factionID)
  if not name then
    return
  end
  return {
    bountySetID = 0,
    celebrationSoundKit = 0,
    description = description or '',
    expansionID = 0,
    factionID = factionID,
    hideRenownLevelUpToast = false,
    highlights = {},
    isUnlocked = true,
    maxLevel = maxLevel or 1,
    name = name,
    renownFanfareSoundKitID = 0,
    renownLevel = 1,
    renownLevelThreshold = 2500,
    renownReputationEarned = 0,
    textureKit = '',
    uiPriority = 0,
    useJourneyUnlockToast = false,
  }
end
