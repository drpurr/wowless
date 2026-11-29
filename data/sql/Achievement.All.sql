-- local addition (wow-ui-mockup): every non-statistic achievement
SELECT a.ID
FROM Achievement AS a
WHERE (a.Flags & 1) = 0
ORDER BY a.ID;
