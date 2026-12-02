-- A small fake of the WoW API, enough to run the add-on outside the game.
-- It is the edge of the test. A test sets what the game would do (load a
-- window, select a recipe, show a prompt, move the cursor) and reads what a
-- player would see: the box next to the Enchant button, and where a prompt
-- is.
--
-- Strict globals are on while the add-on runs: a read or a write of a global
-- that the fake does not define is an error. A frame method that the fake
-- does not know is an error too.

local Fake = {}
Fake.realPrint = print

local methods = {}
function methods:SetScript(what, fn) self.scripts[what] = { fn } end
function methods:HookScript(what, fn)
  self.scripts[what] = self.scripts[what] or {}
  table.insert(self.scripts[what], fn)
end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:UnregisterEvent(event) self.events[event] = nil end
function methods:SetText(text) self.text = text end
function methods:GetText() return rawget(self, "text") end
function methods:GetStringWidth() return 70 end
function methods:SetShown(shown) self.shown = shown end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:IsShown() return self.shown end
-- A frame is visible if it and each parent are shown.
function methods:IsVisible()
  return self.shown and (not self.parent or self.parent:IsVisible())
end
function methods:SetChecked(checked) self.checked = checked end
function methods:GetChecked() return rawget(self, "checked") end
function methods:ClearAllPoints() self.points = {} end
function methods:SetPoint(point, relativeTo, relativePoint, x, y)
  self.points[#self.points + 1] = { point, relativeTo, relativePoint, x, y }
  Fake.moves = Fake.moves + 1
end
function methods:SetClampedToScreen(clamped) self.clamped = clamped end
function methods:GetCenter() return rawget(self, "centre"), rawget(self, "centreY") end
function methods:GetEffectiveScale() return Fake.scale end
function methods:SetOwner() end
function methods:SetSize() end

function Fake.New(kind, parent, template)
  local widget = { kind = kind, parent = parent or false, template = template, scripts = {}, events = {},
    shown = true, clamped = false, points = {} }
  Fake.widgets[#Fake.widgets + 1] = widget
  return setmetatable(widget, { __index = function(_, key)
    return methods[key] or error("unknown frame method: " .. tostring(key), 2)
  end })
end

--- Runs a script of a widget, as the game does.
function Fake.Run(widget, what, ...)
  for _, fn in ipairs(widget.scripts[what] or {}) do fn(widget, ...) end
end

local SCREEN = "screen"
local TEXTS = {
  REPLACE_ENCHANT = 'Do you want to replace "%s" with "%s"?',
  BUYOUT_AUCTION_CONFIRMATION = "Buyout auction for:",
  BID_AUCTION_CONFIRMATION = "Bid on auction for:",
  CANCEL_AUCTION_CONFIRMATION = "Cancel this auction?",
}

--- Installs the fake API as globals. `saved` is the saved state of the
--- add-on from the last session. Options: `noSignal` (the client does not
--- tell when a prompt opens), `noTexts` (the client does not have the texts
--- of the prompts as globals).
function Fake.Install(saved, options)
  options = options or {}
  Fake.widgets = {}
  Fake.prompts = {}    -- the prompts shown, in order
  Fake.created = {}    -- frames the add-on made
  Fake.noYes = false   -- the prompts have no way to get the accept button
  Fake.chat = {}       -- chat lines
  Fake.finds = 0       -- times the add-on read the list of prompts
  Fake.moves = 0       -- calls of SetPoint
  Fake.timers = {}     -- functions that wait for the next frame
  Fake.opened = {}     -- callbacks for an opened prompt: { fn, owner }
  Fake.cursor = { 800, 400 } -- the cursor, in screen pixels
  Fake.scale = 1       -- screen pixels for one unit of the interface

  local globals = {
    CREATE_PROFESSION_ENCHANT = "Enchant",
    GameTooltip = Fake.New("GameTooltip"),
    UIParent = Fake.New("Frame"),
    CreateFrame = function(kind, _, parent, template)
      local frame = Fake.New(kind, parent, template)
      if template == "CheckboxWithLabelTemplate" then
        rawset(frame, "Text", Fake.New("FontString", frame))
        frame.checked = false
      end
      Fake.created[#Fake.created + 1] = frame
      return frame
    end,
    hooksecurefunc = function(object, method, hook)
      local original = assert(rawget(object, method), "no function to hook: " .. method)
      rawset(object, method, function(...)
        local results = { original(...) }
        hook(...)
        return unpack(results)
      end)
    end,
    StaticPopup_ForEachShownDialog = function(fn)
      Fake.finds = Fake.finds + 1
      for _, prompt in ipairs(Fake.prompts) do
        if prompt.shown then fn(prompt) end
      end
    end,
    PopupEventManager = not options.noSignal and {
      RegisterCallback = function(_, event, fn, owner)
        assert(event == "PopupOpened", "unknown callback: " .. tostring(event))
        Fake.opened[#Fake.opened + 1] = { fn, owner }
      end,
    } or nil,
    C_Timer = { After = function(_, fn) Fake.timers[#Fake.timers + 1] = fn end },
    GetCursorPosition = function() return Fake.cursor[1], Fake.cursor[2] end,
    SlashCmdList = {},
    print = function(text) Fake.chat[#Fake.chat + 1] = text end,
    RunedDB = saved,
  }
  if not options.noTexts then
    for key, value in pairs(TEXTS) do globals[key] = value end
  end
  for key, value in pairs(globals) do
    rawset(_G, key, value)
  end
  -- Globals the add-on can read as nil, and globals it can create.
  local optional = { ProfessionsFrame = true, AuctionFrame = true, AuctionHouseFrame = true, RunedDB = true,
    StaticPopup_ForEachShownDialog = true, PopupEventManager = true }
  for key in pairs(TEXTS) do optional[key] = true end
  local writable = { RunedDB = true, SLASH_RUNED1 = true }
  setmetatable(_G, {
    __index = function(_, key)
      if optional[key] then return nil end
      error("read of an undefined global: " .. tostring(key), 2)
    end,
    __newindex = function(t, key, value)
      if not writable[key] then error("write of an unexpected global: " .. tostring(key), 2) end
      rawset(t, key, value)
    end,
  })
end

--- Removes the strict mode and the globals of a session, for the next test.
function Fake.Uninstall()
  setmetatable(_G, nil)
  for _, key in ipairs({ "RunedDB", "ProfessionsFrame", "AuctionFrame", "AuctionHouseFrame", "SLASH_RUNED1",
    "PopupEventManager", "StaticPopup_ForEachShownDialog" }) do
    rawset(_G, key, nil)
  end
  for key in pairs(TEXTS) do rawset(_G, key, nil) end
  print = Fake.realPrint
end

--- Sends a game event to each frame that registered it.
function Fake.Event(event, ...)
  for _, widget in ipairs(Fake.widgets) do
    if widget.events[event] then Fake.Run(widget, "OnEvent", event, ...) end
  end
end

--- The game finished the load of an add-on.
function Fake.Loaded(name)
  Fake.Event("ADDON_LOADED", name)
end

--- Runs one frame: the functions that wait for it, then the OnUpdate script
--- of each visible frame.
function Fake.Frame()
  local timers = Fake.timers
  Fake.timers = {}
  for _, fn in ipairs(timers) do fn() end
  for _, widget in ipairs(Fake.widgets) do
    if widget.scripts.OnUpdate and widget:IsVisible() then Fake.Run(widget, "OnUpdate", 0.016) end
  end
end

--- The client has no list of its prompts.
function Fake.RemoveList()
  rawset(_G, "StaticPopup_ForEachShownDialog", nil)
end

--- The game shows the prompt `which` below the top of the screen, and tells
--- that it opened. Its accept button is 100 to the left of its centre and 20
--- below. `text` is its text before the game puts values in. No frame goes
--- by.
function Fake.Show(which, text)
  local prompt = Fake.New("Prompt")
  prompt.which, prompt.centre, prompt.centreY = which, 500, 300
  prompt.dialogInfo = { text = text or TEXTS[which] or TEXTS[which .. "_CONFIRMATION"] or "" }
  prompt:SetPoint("TOP", SCREEN, "TOP", 0, -135)
  if not Fake.noYes then
    local yes = Fake.New("Button", prompt)
    yes.centre, yes.centreY = 400, 280
    rawset(prompt, "GetButton1", function() return yes end)
  else
    rawset(prompt, "GetButton1", false)
  end
  Fake.prompts[#Fake.prompts + 1] = prompt
  for _, callback in ipairs(Fake.opened) do callback[1](callback[2], prompt) end
  return prompt
end

--- The game shows a prompt, and a frame goes by.
function Fake.Open(which, text)
  local prompt = Fake.Show(which, text)
  Fake.Frame()
  return prompt
end

--- The game loads its profession window, closed, with its Enchant button.
--- With `noButton`, the window does not have the button in the expected place.
function Fake.LoadProfessions(noButton)
  local page = Fake.New("Frame")
  page.shown = false
  local button = Fake.New("Button", page)
  rawset(button, "SetTextToFit", function(self, text) self.text = text end)
  Fake.page, Fake.button = page, button
  rawset(_G, "ProfessionsFrame", { CraftingPage = { CreateButton = not noButton and button or nil } })
  Fake.Loaded("Blizzard_Professions")
end

--- The game loads its auction house window, closed, with the name `global`.
function Fake.LoadAuction(global)
  Fake.auction = Fake.New("Frame")
  Fake.auction.shown = false
  rawset(_G, global or "AuctionFrame", Fake.auction)
  Fake.Loaded("Blizzard_AuctionUI")
end

--- The player opens the profession window on a recipe. The button of an
--- enchant has the text "Enchant".
function Fake.Select(buttonText)
  Fake.page.shown = true
  Fake.button:SetTextToFit(buttonText)
end

--- The box of the add-on, or nil if there is none.
function Fake.Box()
  for _, frame in ipairs(Fake.created) do
    if frame.kind == "CheckButton" then return frame end
  end
end

--- The player clicks the box. The game changes its state, then runs the script.
function Fake.ClickBox()
  local box = Fake.Box()
  box.checked = not box.checked
  Fake.Run(box, "OnClick")
end

--- Where a prompt is, as text: "top of the screen", or the place of its
--- accept button from the cursor, in units of the interface: "0, -30" is 30
--- below the cursor.
function Fake.Place(prompt)
  if #prompt.points ~= 1 then return #prompt.points .. " anchors" end
  local p = prompt.points[1]
  if p[2] == SCREEN then return "top of the screen" end
  assert(p[1] == "CENTER" and p[2] == UIParent and p[3] == "BOTTOMLEFT", "an unexpected anchor")
  local yes = prompt.GetButton1 and prompt.GetButton1()
  local dx, dy = yes and yes.centre - prompt.centre or 0, yes and yes.centreY - prompt.centreY or 0
  return ("%g, %g"):format(p[4] + dx - Fake.cursor[1] / Fake.scale, p[5] + dy - Fake.cursor[2] / Fake.scale)
end

return Fake
