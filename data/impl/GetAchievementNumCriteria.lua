local cursor = ...
-- local addition (wow-ui-mockup)
return function(achievementID)
  local n = 0
  for _ in cursor(achievementID) do
    n = n + 1
  end
  return n
end
