-- Runed: the edges. Core.lua holds the decisions.
--
-- The game shows a confirm prompt at the top of the screen, far from the
-- button that you clicked: Enchant for an enchant that replaces one, Buyout
-- at the auction house. This add-on moves such a prompt when it opens: its
-- accept button is then directly below the cursor, which is still on the
-- button that you clicked. Core.KINDS lists the prompts. Other prompts, such
-- as an invite or a duel, stay where they are: one that opens below the
-- cursor can get a click by accident.
--
-- The "Double-click" box next to the Enchant button puts the accept button
-- of the enchant prompt at the cursor: a second click in the same place
-- accepts.
--
-- An add-on cannot accept a prompt: the game blocks that call ("Interface
-- action failed because of an AddOn"). Only a click of the player can.
--
-- Two triggers find a prompt. The game tells when a prompt opens
-- (PopupEventManager). As a second way, a frame check runs while the
-- profession window shows an enchant or the auction house is open. /runed
-- prints which trigger moved the last prompt.

local ADDON, ns = ...
local Core = ns.Core

local LABEL = "Double-click"
local TIP = "The prompt to replace an enchant opens with its Yes button here. Click two times to enchant."
local TAG = "|cff66ccffRuned|r: "

-- The kind of a prompt by its text, for a client with different names.
local TEXTS = {}
for text, kind in pairs({
  [REPLACE_ENCHANT or false] = "enchant",
  [BUYOUT_AUCTION_CONFIRMATION or false] = "auction",
  [BID_AUCTION_CONFIRMATION or false] = "auction",
  [CANCEL_AUCTION_CONFIRMATION or false] = "auction",
}) do
  if type(text) == "string" then TEXTS[text] = kind end
end

-- The box, after the game loads its profession window.
local box

-- The prompt that Visit found, the prompt that the frame check last saw, and
-- the last move as text for /runed.
local found, seen
local last = "none"

--- The kind of a prompt of the game, or nil for one that stays where it is.
local function Kind(prompt)
  if type(prompt) ~= "table" then return nil end
  local info = prompt.dialogInfo
  return Core.Kind(prompt.which, type(info) == "table" and info.text, TEXTS)
end

local function Visit(prompt)
  if Kind(prompt) then found = prompt end
end

--- A prompt that the game shows now and that this add-on moves, or nil.
local function FindPrompt()
  found = nil
  if StaticPopup_ForEachShownDialog then StaticPopup_ForEachShownDialog(Visit) end
  return found
end

--- Moves a prompt: its accept button goes below the cursor position `cx`,
--- `cy` (in screen pixels), or at it for a double-click.
local function Move(prompt, cx, cy, trigger)
  local kind = Kind(prompt)
  local scale = prompt:GetEffectiveScale()
  local accept = prompt.GetButton1 and prompt:GetButton1()
  local x, y = prompt:GetCenter()
  local acceptX, acceptY
  if type(accept) == "table" then acceptX, acceptY = accept:GetCenter() end
  local drop = Core.Drop(kind, box ~= nil and box:IsVisible(), Core.Double(RunedDB))
  prompt:ClearAllPoints()
  prompt:SetClampedToScreen(true) -- the cursor can be at an edge of the screen
  prompt:SetPoint("CENTER", UIParent, "BOTTOMLEFT",
    cx / scale + Core.Offset(x, acceptX), cy / scale - drop + Core.Offset(y, acceptY))
  last = kind .. (drop == 0 and ", at the cursor" or ", below the cursor") .. ", by the " .. trigger
end

--- The frame check: runs each frame while a window of this add-on is open.
--- Moves a prompt that the first trigger did not move.
local function Check()
  local prompt = FindPrompt()
  if prompt == seen then return end
  seen = prompt
  if not prompt then return end
  local cx, cy = GetCursorPosition()
  Move(prompt, cx, cy, "frame check")
end

--- The game tells that a prompt opened. The game sets the size of the prompt
--- after this, so the move runs again in the next frame, for the same cursor
--- position.
local function OnOpened(_, prompt)
  if not Kind(prompt) then return end
  seen = prompt
  local cx, cy = GetCursorPosition()
  Move(prompt, cx, cy, "signal of the game")
  C_Timer.After(0, function()
    if prompt:IsShown() and Kind(prompt) then Move(prompt, cx, cy, "signal of the game") end
  end)
end

--- Makes the box next to the Enchant button. Returns false if the profession
--- window of the game is not loaded, or does not have the expected parts.
local function Setup()
  local page = type(ProfessionsFrame) == "table" and ProfessionsFrame.CraftingPage
  local button = type(page) == "table" and page.CreateButton
  if type(button) ~= "table" or not button.SetTextToFit then return false end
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
  box:SetScript("OnUpdate", Check)
  return true
end

--- Starts the frame check for the auction house. Returns false if the game
--- did not load its auction house window.
local function SetupAuction()
  local window = AuctionFrame or AuctionHouseFrame
  if type(window) ~= "table" then return false end
  -- A child of the window: the game stops the script while it is closed.
  CreateFrame("Frame", nil, window):SetScript("OnUpdate", Check)
  return true
end

-- The game loads its profession and auction house windows on demand, so
-- each setup waits for its window. The saved state is there from the
-- ADDON_LOADED of this add-on.
local loaded, hasBox, hasAuction = false, false, false
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
  loaded = loaded or name == ADDON
  if not loaded then return end
  hasBox = hasBox or Setup()
  hasAuction = hasAuction or SetupAuction()
  if hasBox and hasAuction then self:UnregisterEvent(event) end
end)

local signal = type(PopupEventManager) == "table" and PopupEventManager.RegisterCallback ~= nil
if signal then
  PopupEventManager:RegisterCallback("PopupOpened", OnOpened, events)
end

SLASH_RUNED1 = "/runed"
SlashCmdList.RUNED = function()
  print(TAG .. "box " .. (not box and "not made" or box:IsVisible() and "visible" or "hidden")
    .. ", double-click " .. (Core.Double(RunedDB) and "on" or "off")
    .. ", signal of the game " .. (signal and "found" or "not found")
    .. ", auction house check " .. (hasAuction and "ready" or "not ready") .. ".")
  print(TAG .. "last prompt: " .. last .. ".")
  if not StaticPopup_ForEachShownDialog then
    print(TAG .. "this client has no list of its prompts.")
    return
  end
  StaticPopup_ForEachShownDialog(function(prompt)
    print(TAG .. "open prompt " .. tostring(prompt.which) .. ": " .. (Kind(prompt) or "not moved") .. ".")
  end)
end
