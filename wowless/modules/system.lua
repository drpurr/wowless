return function()
  local isLoggedIn = false
  local rootWidth, rootHeight, uiScale = 1280, 720, 1
  local physicalWidth, physicalHeight = 1280, 720
  return {
    -- Client probe at 3440x1440, uiScale 0.66 gave 2779.80 x 1163.64: root units divided by the UI scale.
    GetScreenHeight = function()
      return rootHeight / uiScale
    end,
    GetScreenWidth = function()
      return rootWidth / uiScale
    end,
    GetPhysicalScreenSize = function()
      return physicalWidth, physicalHeight
    end,
    -- Root frame size in screen units, before the UI scale.
    GetRootSize = function()
      return rootWidth, rootHeight
    end,
    IsLoggedIn = function()
      return isLoggedIn
    end,
    LogIn = function()
      assert(not isLoggedIn)
      isLoggedIn = true
    end,
    SetScreen = function(width, height, scale)
      physicalWidth, physicalHeight = width, height
      rootWidth, rootHeight, uiScale = 768 * (width / height), 768, scale
    end,
  }
end
