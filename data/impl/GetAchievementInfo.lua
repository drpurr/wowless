local listCursor, infoSql = ...
-- local addition (wow-ui-mockup): GetAchievementInfo(achievementID) or (categoryID, index).
-- shortcut: nothing completed, earned by nobody.
return function(a, index)
  local id = a
  if index then
    local i = 0
    id = nil
    for aid in listCursor(a) do
      i = i + 1
      if i == index then
        id = aid
        break
      end
    end
  end
  if not id then
    return
  end
  local aid, name, points, description, flags, icon, reward = infoSql(id)
  if not aid then
    return
  end
  return aid, name or '', points or 0, false, 0, 0, 0, description or '', flags or 0, icon or 0, reward or '', false, false, '', false
end
