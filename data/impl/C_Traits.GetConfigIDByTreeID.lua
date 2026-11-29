-- local addition (wow-ui-mockup): each system tree (e.g. Forever's Legacy trees) gets its own config ID,
-- 2000000 + treeID; C_Traits.GetConfigInfo / GetNodeInfo accept those.
return function(treeID)
  return treeID and 2000000 + treeID or nil
end
