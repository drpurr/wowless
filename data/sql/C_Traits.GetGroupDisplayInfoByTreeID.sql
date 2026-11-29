SELECT
  g.TraitNodeGroupID,
  s.DisplayName_lang,
  s.SpellIconFileID,
  g.OrderIndex,
  g.SkillLineID
FROM TraitNodeGroupDisplayInfo AS g
INNER JOIN SkillLine AS s ON g.SkillLineID = s.ID
WHERE g.TraitTreeID = ?1
ORDER BY g.OrderIndex;
