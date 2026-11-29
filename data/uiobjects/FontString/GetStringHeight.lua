local fontinstance = ...
return function(self)
  return select(2, fontinstance.Measure(self)) or 0
end
