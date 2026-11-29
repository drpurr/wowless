-- local addition (wow-ui-mockup): an achievement's criteria are the children of its criteria tree
SELECT
  t.Description_lang,
  COALESCE(c.Type, 0),
  t.Amount,
  COALESCE(c.Asset, 0),
  t.ID,
  t.Flags
FROM Achievement AS a
INNER JOIN CriteriaTree AS t ON t.Parent = a.Criteria_tree
LEFT JOIN Criteria AS c ON t.CriteriaID = c.ID
WHERE a.ID = ?1
ORDER BY t.OrderIndex, t.ID;
