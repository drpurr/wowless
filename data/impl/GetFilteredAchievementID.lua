local cursor = ...
-- local addition (wow-ui-mockup): index into GetNumFilteredAchievements' list
return function(index)
  local i = 0
  for id in cursor() do
    i = i + 1
    if i == index then
      return id
    end
  end
end
