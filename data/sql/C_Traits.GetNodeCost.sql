SELECT
  c.TraitCurrencyID,
  c.Amount
FROM TraitNodeXTraitCost AS x
INNER JOIN TraitCost AS c ON x.TraitCostID = c.ID
WHERE x.TraitNodeID = ?1
UNION ALL
SELECT
  c.TraitCurrencyID,
  c.Amount
FROM TraitNodeGroupXTraitNode AS g
INNER JOIN TraitNodeGroupXTraitCost AS x ON g.TraitNodeGroupID = x.TraitNodeGroupID
INNER JOIN TraitCost AS c ON x.TraitCostID = c.ID
WHERE g.TraitNodeID = ?1;
