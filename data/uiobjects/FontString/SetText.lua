local dirty = ...
return function(self, text)
  if type(text) == 'number' then
    text = tostring(text)
  end
  self.text = type(text) == 'string' and text or nil
  dirty.SetDirty(self) -- local addition (wow-ui-mockup): text-sized strings resize
end
