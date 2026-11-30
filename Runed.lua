-- Runed: the edges. Core.lua holds the decisions.
--
-- An enchant on an item that has one makes the game ask "Do you want to
-- replace ...?" in a prompt at the top of the screen, far from the Enchant
-- button. While the profession window shows an enchant, this add-on looks
-- for that prompt each frame and moves it. With the "Double-click" box on,
-- the Yes button is then on the Enchant button: a second click in the same
-- place accepts. With the box off, the Yes button is directly below.
--
-- An add-on cannot accept the prompt: the game blocks that call ("Interface
-- action failed because of an AddOn"). Only a click of the player can.
--
-- At other times the add-on does no work, and a prompt stays as it is.
-- /runed prints the state of the add-on, to find a fault.

local ADDON, ns = ...
local Core = ns.Core

local LABEL = "Double-click"
local TIP = "The prompt to replace an enchant opens with its Yes button here. Click two times to enchant."
local GAP = 4 -- between the Enchant button and the prompt
local TAG = "|cff66ccffRuned|r: "

-- The Enchant button and the box, after the game loads its profession window.
local enchantButton, box

-- The replace prompt that Visit found, the prompt that the add-on last acted
-- on, and that action as text for /runed.
local found, handled
local last = "none"

local function Visit(prompt)
  if type(prompt) ~= "table" then return end
  local info = prompt.dialogInfo
  if Core.IsPrompt(prompt.which, type(info) == "table" and info.text, REPLACE_ENCHANT) then
    found = prompt
  end
end

--- The replace prompt that the game shows now, or nil.
local function FindPrompt()
  found = nil
  if StaticPopup_ForEachShownDialog then StaticPopup_ForEachShownDialog(Visit) end
  return found
end

--- Runs each frame while the box is visible: the profession window shows an
--- enchant. Moves a replace prompt one time.
local function OnUpdate()
  local prompt = FindPrompt()
  if prompt == handled then return end
  handled = prompt
  if not prompt then return end
  local yes = prompt.GetButton1 and prompt:GetButton1()
  local x, y = prompt:GetCenter()
  local yesX, yesY
  if type(yes) == "table" then yesX, yesY = yes:GetCenter() end
  prompt:ClearAllPoints()
  prompt:SetClampedToScreen(true) -- the window can be at an edge of the screen
  if Core.Double(RunedDB) then
    last = "on the button"
    prompt:SetPoint("CENTER", enchantButton, "CENTER", Core.Offset(x, yesX), Core.Offset(y, yesY))
  else
    last = "below the button"
    prompt:SetPoint("TOP", enchantButton, "BOTTOM", Core.Offset(x, yesX), -GAP)
  end
end

--- Makes the box next to the Enchant button. Returns false if the profession
--- window of the game is not loaded, or does not have the expected parts.
local function Setup()
  local page = type(ProfessionsFrame) == "table" and ProfessionsFrame.CraftingPage
  local button = type(page) == "table" and page.CreateButton
  if type(button) ~= "table" or not button.SetTextToFit then return false end
  enchantButton = button
  -- A child of the button: it hides with the button.
  box = CreateFrame("CheckButton", nil, button, "CheckboxWithLabelTemplate")
  box:SetSize(26, 26)
  box.Text:SetText(LABEL)
  box:SetPoint("RIGHT", button, "LEFT", -(box.Text:GetStringWidth() + 12), 0)
  box:SetChecked(Core.Double(RunedDB))
  box:HookScript("OnClick", function(self)
    RunedDB = { double = self:GetChecked() and true or false }
  end)
  box:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(TIP)
    GameTooltip:Show()
  end)
  box:HookScript("OnLeave", function() GameTooltip:Hide() end)
  -- The button has the text "Enchant" only for an enchant.
  local function Update()
    box:SetShown(button:GetText() == CREATE_PROFESSION_ENCHANT)
  end
  hooksecurefunc(button, "SetTextToFit", Update)
  Update()
  -- The game stops this script while the box is not visible.
  box:SetScript("OnUpdate", OnUpdate)
  return true
end

-- The game loads its profession window on demand, so the box waits for it.
-- The saved state is there from the ADDON_LOADED of this add-on.
local loaded = false
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
  loaded = loaded or name == ADDON
  if loaded and Setup() then self:UnregisterEvent(event) end
end)

SLASH_RUNED1 = "/runed"
SlashCmdList.RUNED = function()
  print(TAG .. "box " .. (not box and "not made" or box:IsVisible() and "visible" or "hidden")
    .. ", double-click " .. (Core.Double(RunedDB) and "on" or "off") .. ", last prompt " .. last .. ".")
  if not StaticPopup_ForEachShownDialog then
    print(TAG .. "this client has no list of its prompts.")
    return
  end
  StaticPopup_ForEachShownDialog(function(prompt)
    local replace = prompt == FindPrompt()
    print(TAG .. "prompt " .. tostring(prompt.which) .. (replace and ": the replace prompt." or ": not the replace prompt."))
  end)
end
