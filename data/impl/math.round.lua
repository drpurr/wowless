-- Half away from zero, at decimalPlaces.
return function(v, places)
  local m = 10 ^ (places or 0)
  local x = v * m
  return (x >= 0 and math.floor(x + 0.5) or math.ceil(x - 0.5)) / m
end
