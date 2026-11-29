-- local addition (wow-ui-mockup): Forever client extension, was a stub
return function(str, suffix)
  return suffix == '' or str:sub(-#suffix) == suffix
end
