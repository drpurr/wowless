local sql = ...
-- local addition (wow-ui-mockup)
return function(categoryID)
  local name, parent = sql(categoryID)
  if not name then
    return '', -1, 0
  end
  return name, parent, 0
end
