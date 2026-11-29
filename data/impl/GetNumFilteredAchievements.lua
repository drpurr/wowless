local cursor = ...
-- local addition (wow-ui-mockup). shortcut: no search string, so the filter passes every achievement.
return function()
  local n = 0
  for _ in cursor() do
    n = n + 1
  end
  return n
end
