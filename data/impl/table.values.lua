-- local addition (wow-ui-mockup): Forever client extension, was a stub
return function(t)
  local values = {}
  for _, v in pairs(t) do
    table.insert(values, v)
  end
  return values
end
