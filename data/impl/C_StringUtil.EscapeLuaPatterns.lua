-- local addition (wow-ui-mockup): Forever client extension, was a stub
return function(text)
  return (text:gsub('[%^%$%(%)%%%.%[%]%*%+%-%?]', '%%%0'))
end
