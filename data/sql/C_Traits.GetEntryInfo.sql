SELECT
  e.TraitDefinitionID,
  e.MaxRanks,
  e.NodeEntryType,
  e.TraitSubTreeID
FROM TraitNodeEntry AS e
WHERE e.ID = ?1;
