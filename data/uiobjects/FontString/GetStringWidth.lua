local fontinstance = ...
return function(self)
  return (fontinstance.Measure(self)) or 0
end
