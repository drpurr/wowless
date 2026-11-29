-- local addition (wow-ui-mockup): Forever client extension, was a stub
return function(str, sub)
  return str:find(sub, 1, true) ~= nil
end
