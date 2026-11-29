-- Wraps into [lo, hi).
return function(v, lo, hi)
  return lo + (v - lo) % (hi - lo)
end
