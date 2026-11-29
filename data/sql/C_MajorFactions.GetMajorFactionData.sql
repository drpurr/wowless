-- local addition (wow-ui-mockup): a major faction is the Covenant row that names it (e.g. Forever's Legacy Rank)
SELECT
  c.Name_lang,
  c.Description_lang,
  (SELECT MAX(r.Level) FROM RenownRewards AS r WHERE r.CovenantID = c.ID) AS maxLevel
FROM Covenant AS c
WHERE c.FactionID = ?1;
