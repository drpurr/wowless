-- local addition (wow-ui-mockup): Forever client extension, was a stub
return function(str, chars)
  chars = (chars or ' \r\n\t'):gsub('[%]%^%-%%]', '%%%0')
  return (str:gsub('[' .. chars .. ']+$', ''))
end
