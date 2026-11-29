-- local addition (wow-ui-mockup): edges that lead into a node (its prerequisites)
SELECT COUNT(*)
FROM TraitEdge AS edge
WHERE edge.RightTraitNodeID = ?1;
