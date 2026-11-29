local sql = ...
-- local addition (wow-ui-mockup)
return function(_, entryID)
  local definitionID, maxRanks, entryType, subTreeID = sql(entryID)
  if not maxRanks then
    return
  end
  return {
    conditionIDs = {},
    definitionID = definitionID ~= 0 and definitionID or nil,
    isAvailable = true,
    isDisplayError = false,
    maxRanks = maxRanks,
    subTreeID = subTreeID ~= 0 and subTreeID or nil,
    type = entryType,
  }
end
