local sql = ...
-- local addition (wow-ui-mockup)
return function(achievementID)
  local _, _, _, _, _, _, _, category = sql(achievementID)
  return category or -1
end
