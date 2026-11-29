local units, sql = ...
-- local addition (wow-ui-mockup). shortcut: nothing spent yet, so spend gates are unmet; level gates use the player level.
return function(_, condID)
  local id, condType, spent, currencyID, level, questID, achievementID, specSetID, granted = sql(condID)
  if not id then
    return
  end
  local function nz(v)
    return v ~= 0 and v or nil
  end
  local isMet = (spent or 0) == 0 and (level or 0) <= units.player.level
  return {
    condID = id,
    type = condType,
    isAlwaysMet = (spent or 0) == 0 and (level or 0) == 0 and (questID or 0) == 0 and (achievementID or 0) == 0,
    isGate = nz(spent) ~= nil,
    isMet = isMet,
    isSufficient = isMet,
    spentAmountRequired = nz(spent),
    traitCurrencyID = nz(currencyID),
    playerLevel = nz(level),
    questID = nz(questID),
    achievementID = nz(achievementID),
    specSetID = nz(specSetID),
    ranksGranted = nz(granted),
  }
end
