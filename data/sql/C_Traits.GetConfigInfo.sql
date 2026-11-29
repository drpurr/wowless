SELECT
  sxt.TraitTreeID AS treeId,
  spec.Name_lang AS specName
FROM SkillLine AS sl
INNER JOIN ChrClasses AS class ON sl.DisplayName_lang = class.Name_lang
INNER JOIN ChrSpecialization AS spec ON class.ID = spec.ClassID
INNER JOIN SkillLineXTraitTree AS sxt ON sl.ID = sxt.SkillLineID

WHERE
  (sl.Flags & 1048) = 1048
  AND spec.ID = ?1

-- local addition (wow-ui-mockup): Forever (wowf) ties each class's one tree to a talent-tab skill line,
-- with no class link in the loaded tables. Mapping inferred from the class-unique tree names.
UNION ALL
SELECT
  sxt.TraitTreeID AS treeId,
  spec.Name_lang AS specName
FROM (
  SELECT 1 AS classId, 26 AS skillId -- Warrior: Arms
  UNION ALL SELECT 2, 184 -- Paladin: Retribution
  UNION ALL SELECT 3, 50 -- Hunter: Beast Mastery
  UNION ALL SELECT 4, 38 -- Rogue: Combat
  UNION ALL SELECT 5, 613 -- Priest: Discipline
  UNION ALL SELECT 7, 373 -- Shaman: Enhancement
  UNION ALL SELECT 8, 237 -- Mage: Arcane
  UNION ALL SELECT 9, 354 -- Warlock: Demonology
  UNION ALL SELECT 11, 574 -- Druid: Balance
) AS m
INNER JOIN ChrSpecialization AS spec ON m.classId = spec.ClassID
INNER JOIN SkillLineXTraitTree AS sxt ON m.skillId = sxt.SkillLineID
WHERE spec.ID = ?1;
