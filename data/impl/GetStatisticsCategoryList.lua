local cursor = ...
-- local addition (wow-ui-mockup): the Statistics tree (root 1)
return function()
  local parents, ids = {}, {}
  for id, parent in cursor() do
    parents[id] = parent
    table.insert(ids, id)
  end
  local t = {}
  for _, id in ipairs(ids) do
    local r, seen = id, 0
    while parents[r] and parents[r] ~= -1 and seen < 32 do
      r, seen = parents[r], seen + 1
    end
    if r == 1 then
      table.insert(t, id)
    end
  end
  return t
end
