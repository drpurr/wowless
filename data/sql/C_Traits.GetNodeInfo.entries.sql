SELECT
  nodeXentry.TraitNodeEntryID AS ID, -- local fix (wow-ui-mockup): GetNodeInfo.lua reads .ID
  entry.MaxRanks
FROM TraitNodeXTraitNodeEntry AS nodeXentry
INNER JOIN TraitNodeEntry AS entry ON nodeXentry.TraitNodeEntryID = entry.ID
WHERE
  nodeXentry.TraitNodeID = ?1
