local sql = ...
-- local addition (wow-ui-mockup)
return function(achievementID)
  return (sql(achievementID)) ~= nil
end
