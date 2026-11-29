-- local addition (wow-ui-mockup): levels that grant a reward
SELECT DISTINCT r.Level
FROM RenownRewards AS r
INNER JOIN Covenant AS c ON r.CovenantID = c.ID
WHERE c.FactionID = ?1;
