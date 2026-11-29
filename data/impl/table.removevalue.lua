-- local addition (wow-ui-mockup): Forever client extension, was a stub
-- removes every occurrence (tDeleteItem)
return function(t, value)
  local removed = 0
  for i = #t, 1, -1 do
    if t[i] == value then
      table.remove(t, i)
      removed = removed + 1
    end
  end
  return removed
end
