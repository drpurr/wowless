return function(self, tex)
  self.colorTextureR = nil
  self.colorTextureG = nil
  self.colorTextureB = nil
  self.colorTextureA = nil
  self.atlas = nil
  self.atlasRect = nil
  self.texture = tex ~= nil and (tonumber(tex) or tostring(tex)) or nil -- local fix (wow-ui-mockup): nil clears
  return true
end
