local fontinstance = ...
return function(self)
  return self.fontstring and select(2, fontinstance.Measure(self.fontstring)) or 0
end
