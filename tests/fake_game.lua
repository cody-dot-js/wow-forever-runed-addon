-- A small fake of the WoW API, enough to run the add-on outside the game.
-- It is the edge of the test. A test sets what the game would do (load the
-- profession window, select a recipe, show a prompt) and reads what a player
-- would see: the box next to the Enchant button, where a prompt is, and
-- which prompt got a click on Yes.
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
-- A frame is visible if it and each parent are shown.
function methods:IsVisible()
  return self.shown and (not self.parent or self.parent:IsVisible())
end
function methods:SetChecked(checked) self.checked = checked end
function methods:GetChecked() return rawget(self, "checked") end
function methods:ClearAllPoints() self.points = {} end
function methods:SetPoint(point, relativeTo, relativePoint, x, y)
  self.points[#self.points + 1] = { point, relativeTo, relativePoint, x, y }
end
function methods:SetClampedToScreen(clamped) self.clamped = clamped end
function methods:GetCenter() return rawget(self, "centre"), rawget(self, "centreY") end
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
local REPLACE_TEXT = 'Do you want to replace "%s" with "%s"?'

--- Installs the fake API as globals. `saved` is the saved state of the
--- add-on from the last session.
function Fake.Install(saved)
  Fake.widgets = {}
  Fake.prompts = {}    -- the prompts shown, in order
  Fake.created = {}    -- frames the add-on made
  Fake.noYes = false   -- the prompts have no way to get the Yes button
  Fake.chat = {}       -- chat lines
  Fake.finds = 0       -- times the add-on read the list of prompts
  Fake.noList = false  -- this client has no list of its prompts

  local globals = {
    CREATE_PROFESSION_ENCHANT = "Enchant",
    GameTooltip = Fake.New("GameTooltip"),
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
    SlashCmdList = {},
    print = function(text) Fake.chat[#Fake.chat + 1] = text end,
    REPLACE_ENCHANT = REPLACE_TEXT,
    RunedDB = saved,
  }
  for key, value in pairs(globals) do
    rawset(_G, key, value)
  end
  -- Globals the add-on can read as nil, and globals it can create.
  local optional = { ProfessionsFrame = true, RunedDB = true, StaticPopup_ForEachShownDialog = true }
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
  for _, key in ipairs({ "RunedDB", "ProfessionsFrame", "SLASH_RUNED1" }) do
    rawset(_G, key, nil)
  end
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

--- Runs one frame: the OnUpdate script of each visible frame.
function Fake.Frame()
  for _, widget in ipairs(Fake.widgets) do
    if widget.scripts.OnUpdate and widget:IsVisible() then Fake.Run(widget, "OnUpdate", 0.016) end
  end
end

--- The client has no list of its prompts.
function Fake.RemoveList()
  rawset(_G, "StaticPopup_ForEachShownDialog", nil)
end

--- The game shows the prompt `which` below the top of the screen, with no
--- event. Its Yes button is 100 to the left of its centre and 20 below. `text` is its
--- text before the game puts values in; the default is the replace text.
function Fake.Show(which, text)
  local prompt = Fake.New("Prompt")
  prompt.which, prompt.centre, prompt.centreY = which, 500, 300
  prompt.dialogInfo = { text = text or REPLACE_TEXT }
  prompt:SetPoint("TOP", SCREEN, "TOP", 0, -135)
  if not Fake.noYes then
    local yes = Fake.New("Button", prompt)
    yes.centre, yes.centreY = 400, 280
    rawset(prompt, "GetButton1", function() return yes end)
  else
    rawset(prompt, "GetButton1", false)
  end
  Fake.prompts[#Fake.prompts + 1] = prompt
  return prompt
end

--- The player enchants an item that has an enchant: the game shows the
--- replace prompt, and a frame goes by.
function Fake.Replace(which)
  local prompt = Fake.Show(which or "REPLACE_ENCHANT")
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

--- Where a prompt is, as text: its anchor, or "top of the screen".
function Fake.Place(prompt)
  local p = prompt.points[#prompt.points]
  if #prompt.points ~= 1 then return #prompt.points .. " anchors" end
  if p[2] == SCREEN then return "top of the screen" end
  return ("%s at %s of %s, %d, %d"):format(p[1], p[3], p[2] == Fake.button and "the Enchant button" or "?", p[4], p[5])
end

return Fake
