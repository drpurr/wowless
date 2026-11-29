-- local addition (wow-ui-mockup): Forever client extension, was a stub
return function(t, index)
  local n = #t
  local value = t[index]
  t[index] = t[n]
  t[n] = nil
  return value
end
