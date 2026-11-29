return function(self, text)
  self.fontstring = self.fontstring or self:CreateFontString()
  -- local addition (wow-ui-mockup): unanchored button text sits at the button's centre, as in the client.
  if self.fontstring:GetNumPoints() == 0 then
    self.fontstring:SetPoint('CENTER')
  end
  self.fontstring:SetText(text)
end
