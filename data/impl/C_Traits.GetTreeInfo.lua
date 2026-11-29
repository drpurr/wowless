local sql = ...
-- local addition (wow-ui-mockup). shortcut: no gates; Forever's FrameXML fills zoom and button size.
return function(_, treeID)
  local id, rootNodeID, title = sql(treeID)
  if not id then
    return
  end
  return {
    ID = id,
    gates = {},
    hideSingleRankNumbers = false,
    rootNodeID = rootNodeID ~= 0 and rootNodeID or nil,
    titleText = title ~= '' and title or nil,
    uiTextureKit = '',
    cannotRefund = false,
  }
end
