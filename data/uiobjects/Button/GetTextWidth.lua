local fontinstance = ...
return function(self)
  return self.fontstring and (fontinstance.Measure(self.fontstring)) or 0
end
