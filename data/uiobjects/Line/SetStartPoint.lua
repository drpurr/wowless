local uiobjects = ...
-- local addition (wow-ui-mockup): remember the endpoint; frame0 dump resolves it.
return function(self, point, relativeTo, x, y)
  if type(relativeTo) == 'string' then
    relativeTo = _G[relativeTo]
  end
  -- relativeTo arrives as wowless's internal object (input type uiobject: Region)
  local rel = type(relativeTo) == 'table' and (uiobjects.UserData(relativeTo) or relativeTo) or self.parent
  self.lineStart = { point = (point or 'CENTER'):upper(), relativeTo = rel, x = x or 0, y = y or 0 }
end
