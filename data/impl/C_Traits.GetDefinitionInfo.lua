local sql = ...
-- local addition (wow-ui-mockup)
return function(definitionID)
  local spellID, name, subtext, description, icon, overrides = sql(definitionID)
  if spellID == nil then
    return
  end
  local function str(s)
    return s ~= '' and s or nil
  end
  return {
    spellID = spellID ~= 0 and spellID or nil,
    overrideName = str(name),
    overrideSubtext = str(subtext),
    overrideDescription = str(description),
    overrideIcon = icon ~= 0 and icon or nil,
    overriddenSpellID = overrides ~= 0 and overrides or nil,
  }
end
