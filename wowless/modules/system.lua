return function()
  local isLoggedIn = false
  local screenHeight = 720
  local screenWidth = 1280
  return {
    GetScreenHeight = function()
      return screenHeight
    end,
    GetScreenWidth = function()
      return screenWidth
    end,
    IsLoggedIn = function()
      return isLoggedIn
    end,
    LogIn = function()
      assert(not isLoggedIn)
      isLoggedIn = true
    end,
    SetPhysicalScreenSize = function(width, height)
      -- Root screen units; unverified against the client; see wow-ui-mockup probe.
      screenWidth, screenHeight = 768 * (width / height), 768
    end,
  }
end
