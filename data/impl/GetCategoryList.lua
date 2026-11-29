local cursor = ...
-- local addition (wow-ui-mockup): all categories except the Statistics tree (root 1).
-- shortcut: no guild categories; nothing is completed.
return function()
  local parents, ids = {}, {}
  for id, parent in cursor() do
    parents[id] = parent
    table.insert(ids, id)
  end
  local function root(id)
    local seen = 0
    while parents[id] and parents[id] ~= -1 and seen < 32 do
      id, seen = parents[id], seen + 1
    end
    return id
  end
  local t = {}
  for _, id in ipairs(ids) do
    if root(id) ~= 1 then
      table.insert(t, id)
    end
  end
  return t
end
