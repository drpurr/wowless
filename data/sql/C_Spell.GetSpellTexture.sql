SELECT m.SpellIconFileDataID
FROM SpellMisc AS m
WHERE m.SpellID = ?1
ORDER BY m.DifficultyID
LIMIT 1;
