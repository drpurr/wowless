local cursor = ...
-- local addition (wow-ui-mockup). shortcut: no progress on any criterion.
return function(achievementID, criteriaIndex)
  local i = 0
  for description, ctype, amount, asset, id, flags in cursor(achievementID) do
    i = i + 1
    if i == criteriaIndex then
      local req = amount or 0
      return description or '', ctype or 0, false, 0, req, '', flags or 0, asset or 0, ('0/%d'):format(req), id or 0, true, 0, 0
    end
  end
end
