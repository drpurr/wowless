-- local addition (wow-ui-mockup): Forever client extension, was a stub
return function(str, prefix)
  return str:sub(1, #prefix) == prefix
end
