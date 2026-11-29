SELECT sxt.TraitTreeID AS treeId
FROM SkillLine AS sl
INNER JOIN ChrClasses AS class ON sl.DisplayName_lang = class.Name_lang
INNER JOIN ChrSpecialization AS spec ON class.ID = spec.ClassID
INNER JOIN SkillLineXTraitTree AS sxt ON sl.ID = sxt.SkillLineID

WHERE
  (sl.Flags & 1048) = 1048
  AND spec.ID = ?1

-- local addition (wow-ui-mockup): Forever mapping, see C_Traits.GetConfigInfo.sql.
UNION ALL
SELECT sxt.TraitTreeID AS treeId
FROM (
  SELECT 1 AS classId, 26 AS skillId
  UNION ALL SELECT 2, 184
  UNION ALL SELECT 3, 50
  UNION ALL SELECT 4, 38
  UNION ALL SELECT 5, 613
  UNION ALL SELECT 7, 373
  UNION ALL SELECT 8, 237
  UNION ALL SELECT 9, 354
  UNION ALL SELECT 11, 574
) AS m
INNER JOIN ChrSpecialization AS spec ON m.classId = spec.ClassID
INNER JOIN SkillLineXTraitTree AS sxt ON m.skillId = sxt.SkillLineID
WHERE spec.ID = ?1;
