local scripts = ...
return function(self, value)
  value = not not value
  if value ~= self:IsEnabled() then
    self:SetButtonState(value and 'NORMAL' or 'DISABLED')
    -- local fix (wow-ui-mockup): the client fires OnEnable/OnDisable on a state change.
    scripts.RunScript(self, value and 'OnEnable' or 'OnDisable')
  end
end
