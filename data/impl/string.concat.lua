-- local addition (wow-ui-mockup): Forever client extension, was a stub
return function(...)
  local t = {}
  for i = 1, select('#', ...) do
    t[i] = tostring((select(i, ...)))
  end
  return table.concat(t)
end
