local env, GetColorsSqlCursor = ...
local mixin = require('wowless.util').mixin
-- local change (wow-ui-mockup): decode GlobalColor.Color (ARGB as a 32-bit int) instead of a placeholder.
local function channel(argb, shift)
  return math.floor(argb / 2 ^ shift) % 256 / 255
end
return function()
  local t = {}
  for tag, argb in GetColorsSqlCursor() do
    argb = (argb or 0) % 2 ^ 32
    table.insert(t, {
      baseTag = tag,
      color = mixin({
        r = channel(argb, 16),
        g = channel(argb, 8),
        b = channel(argb, 0),
        a = channel(argb, 24),
      }, env.genv.ColorMixin),
    })
  end
  return t
end
