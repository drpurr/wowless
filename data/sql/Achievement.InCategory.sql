-- local addition (wow-ui-mockup): achievements of a category (statistics, flag 0x1, excluded)
SELECT a.ID
FROM Achievement AS a
WHERE a.Category = ?1 AND (a.Flags & 1) = 0
ORDER BY a.Ui_order, a.ID;
