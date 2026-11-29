local nameSql, textureSql = ...
-- local addition (wow-ui-mockup). shortcut: cast time and range are 0.
return function(spell)
  local id = tonumber(spell)
  local name = id and nameSql(id)
  if not name then
    return
  end
  local icon = textureSql(id) or 136243 -- question mark
  return { name = name, iconID = icon, originalIconID = icon, castTime = 0, minRange = 0, maxRange = 0, spellID = id }
end
