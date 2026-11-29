local cursor = ...
-- local addition (wow-ui-mockup). shortcut: nothing is completed, so all are incomplete.
return function(categoryID)
  local n = 0
  for _ in cursor(categoryID) do
    n = n + 1
  end
  return n, 0, n
end
