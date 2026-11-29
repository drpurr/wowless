local datalua, talents, units, baseSql, entriesSqlCursor, edgesSqlCursor, groupsSqlCursor, conditionsSqlCursor, incomingSql = ...
return function(configID, nodeID)
  -- TODO mix in the state to determine the state dependent fields

  -- local change (wow-ui-mockup): system-tree configs (2000000 + treeID) read like the player's own
  local returnPlayerData = (configID == talents.activeConfigID) or (type(configID) == 'number' and configID > 2000000)
  local returnInspectData = (configID == datalua.globals.Constants.TraitConsts.VIEW_TRAIT_CONFIG_ID)

  local player = units.player
  local specID = (returnPlayerData and player.spec) or (returnInspectData and talents.viewLoadoutSpecID)

  if returnInspectData and not talents.viewLoadoutDataImported then
    error('C_ClassTalents.ViewLoadout should be called before C_Traits.GetNodeInfo when using VIEW_TRAIT_CONFIG_ID')
  end

  -- if not visible: return zeroed out fields
  local zeroedNodeInfo = {
    meetsEdgeRequirements = false,
    entryIDs = {},
    ID = 0,
    posX = 0,
    posY = 0,
    canPurchaseRank = false,
    currentRank = 0,
    visibleEdges = {},
    isVisible = false,
    entryIDsWithCommittedRanks = {},
    maxRanks = 0,
    isCascadeRepurchasable = false,
    flags = 0,
    conditionIDs = {},
    type = 0,
    activeRank = 0,
    groupIDs = {},
    isAvailable = false,
    ranksPurchased = 0,
    canRefundRank = false,
    -- local addition (wow-ui-mockup): required by the wowf structure
    entryIDToRanksIncreased = {},
    isDisplayError = false,
    ranksIncreased = 0,
    totalMaxRanks = 0,
  }

  -- local change (wow-ui-mockup): an unknown config (e.g. before the frame has one) gets the zeroed
  -- node, not nothing: the output is not nilable and SharedTalentFrame calls it that early.
  local foundNodeID, posX, posY, nodeType, nodeFlags = baseSql(nodeID)
  if not foundNodeID or (not returnPlayerData and not returnInspectData) then
    return zeroedNodeInfo
  end

  local isVisible = true
  local forceVisible = false
  local conditions = {}
  local gated = false
  for conditionInfo in conditionsSqlCursor(nodeID) do
    local conditionID = conditionInfo.ID
    local conditionType = conditionInfo.CondType
    local conditionSpec = conditionInfo.specID
    if
      (conditionSpec == specID or 0 == conditionSpec)
      and (
        conditionType == datalua.globals.Enum.TraitConditionType.Visible
        or conditionType == datalua.globals.Enum.TraitConditionType.Granted
      )
    then
      forceVisible = true
    end
    if
      conditionSpec ~= specID
      and 0 ~= conditionSpec
      and conditionType == datalua.globals.Enum.TraitConditionType.Visible
    then
      isVisible = false
    end
    conditions[conditionID] = true
    -- local addition (wow-ui-mockup): nothing is spent yet, so any spend requirement gates the node.
    if (conditionInfo.spentRequired or 0) > 0 then
      gated = true
    end
  end
  local conditionIDs = {}
  for conditionID, _ in pairs(conditions) do
    table.insert(conditionIDs, conditionID)
  end

  isVisible = forceVisible or isVisible
  if not isVisible then
    return zeroedNodeInfo
  end

  local entryIDs = {}
  local maxRanks = 0
  for entryInfo in entriesSqlCursor(nodeID) do
    maxRanks = entryInfo.MaxRanks
    table.insert(entryIDs, entryInfo.ID)
  end

  local visibleEdges = {}
  for edgeInfo in edgesSqlCursor(nodeID) do
    table.insert(visibleEdges, {
      targetNode = edgeInfo.TargetNodeID,
      type = edgeInfo.Type,
      visualStyle = edgeInfo.VisualStyle,
      isActive = false, -- state
    })
  end

  local groupIDs = {}
  for groupID in groupsSqlCursor(nodeID) do
    table.insert(groupIDs, groupID)
  end

  -- local addition (wow-ui-mockup): fresh character state. A node is available when no spend gate
  -- applies, and purchasable when it also has no prerequisite edges (none are purchased yet).
  local isAvailable = not gated
  local meetsEdges = (incomingSql(nodeID) or 0) == 0
  return {
    meetsEdgeRequirements = meetsEdges, -- state
    entryIDs = entryIDs,
    ID = nodeID,
    posX = posX,
    posY = posY,
    canPurchaseRank = isAvailable and meetsEdges and maxRanks > 0, -- state
    currentRank = 0, -- state
    visibleEdges = visibleEdges,
    isVisible = true,
    entryIDsWithCommittedRanks = {}, -- state
    maxRanks = maxRanks,
    isCascadeRepurchasable = false, -- state
    flags = nodeFlags,
    conditionIDs = conditionIDs,
    type = nodeType,
    activeRank = 0, -- state
    groupIDs = groupIDs,
    isAvailable = isAvailable, -- state
    ranksPurchased = 0, -- state
    canRefundRank = false, -- state
    -- local addition (wow-ui-mockup): required by the wowf structure; the first entry is the active one.
    entryIDToRanksIncreased = {},
    isDisplayError = false,
    ranksIncreased = 0,
    totalMaxRanks = maxRanks,
    activeEntry = entryIDs[1] and { entryID = entryIDs[1], rank = 0 } or nil,
  }
end
