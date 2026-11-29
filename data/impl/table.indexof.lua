-- local addition (wow-ui-mockup): Forever client extension, was a stub
return function(t, value)
  for i, v in ipairs(t) do
    if v == value then
      return i
    end
  end
end
