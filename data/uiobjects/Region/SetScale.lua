local dirty = ...
return function(self, scale)
  if scale > 0 then
    self.scale = scale
    dirty.SetDirty(self) -- local addition (wow-ui-mockup): scale changes the rect
  end
end
