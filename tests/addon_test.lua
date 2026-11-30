-- Runs the full add-on on a fake game API and checks what a player sees:
-- the box next to the Enchant button, and where a replace prompt opens.

local H = dofile("tests/helpers.lua")
local Fake = dofile("tests/fake_game.lua")
local eq = H.eq

local DELETE_TEXT = "Do you want to destroy %s?"
local TOP = "top of the screen"
local BELOW = "TOP at BOTTOM of the Enchant button, 100, -4"
local ON = "CENTER at CENTER of the Enchant button, 100, 20"
local TAG = "|cff66ccffRuned|r: "

--- Runs one case in a fresh game: installs the fake with the saved state
--- `saved`, and loads the add-on. With `early`, the game loaded its
--- profession window before this add-on has its saved state.
local function Case(name, saved, body, early)
  Fake.Install(saved)
  local ok, message = xpcall(function()
    H.Load(H.TocFiles())
    if early then Fake.LoadProfessions() end
    body()
  end, debug.traceback)
  Fake.Uninstall()
  if not ok then error(name .. ": " .. message, 0) end
end

--- Finishes the load of the add-on, loads the profession window, and opens
--- it on an enchant.
local function OpenEnchant()
  Fake.Loaded("Runed")
  Fake.LoadProfessions()
  Fake.Select("Enchant")
end

Case("the box is next to the Enchant button, and is off the first time", nil, function()
  Fake.Loaded("Runed")
  eq(Fake.Box(), nil, "box before the game loads its profession window")
  Fake.LoadProfessions()
  Fake.Select("Enchant")
  local box = Fake.Box()
  eq(box.parent, Fake.button, "parent of the box")
  eq(box.Text.text, "Double-click", "label")
  eq(box.points[1][1] .. " " .. box.points[1][3], "RIGHT LEFT", "the box is at the left of the button")
  eq(box.points[1][4], -82, "room for the label between the box and the button")
  eq(box.checked, false, "state")
  eq(box:IsVisible(), true, "visible on an enchant")
  Fake.Loaded("Blizzard_Other")
  local boxes = 0
  for _, frame in ipairs(Fake.created) do boxes = boxes + (frame.kind == "CheckButton" and 1 or 0) end
  eq(boxes, 1, "boxes after one more add-on loads")
end)

Case("with the box off, the prompt opens with its Yes button below the Enchant button", nil, function()
  OpenEnchant()
  local prompt = Fake.Replace()
  eq(Fake.Place(prompt), BELOW, "place of the prompt")
  eq(prompt.clamped, true, "the prompt stays on the screen")
  eq(prompt.shown, true, "the prompt stays open: only the player can accept it")
end)

Case("with the box on, the prompt opens with its Yes button on the Enchant button", nil, function()
  OpenEnchant()
  Fake.ClickBox()
  eq(RunedDB.double, true, "saved state after a click on the box")
  local prompt = Fake.Replace()
  eq(Fake.Place(prompt), ON, "place of the prompt")
  eq(prompt.clamped, true, "the prompt stays on the screen")
  eq(prompt.shown, true, "the prompt stays open: only the player can accept it")
  prompt:Hide()
  Fake.Frame()
  Fake.ClickBox()
  eq(RunedDB.double, false, "saved state after a second click on the box")
  eq(Fake.Place(Fake.Replace()), BELOW, "place of the next prompt")
end)

Case("the box is on after a login with the saved state on", { double = true }, function()
  OpenEnchant()
  eq(Fake.Box().checked, true, "state of the box")
  eq(Fake.Place(Fake.Replace()), ON, "place of the prompt")
end)

Case("a saved state with a wrong shape is off, with no error", "yes", function()
  OpenEnchant()
  eq(Fake.Box().checked, false, "state of the box")
  eq(Fake.Place(Fake.Replace()), BELOW, "place of the prompt")
end)

Case("a different prompt stays as it is", { double = true }, function()
  OpenEnchant()
  local other = Fake.Show("DELETE_ITEM", DELETE_TEXT)
  local trade = Fake.Show("TRADE_REPLACE_ENCHANT")
  Fake.Frame()
  Fake.Replace()
  eq(Fake.Place(other), TOP, "place of a different prompt")
  eq(Fake.Place(trade), TOP, "place of the prompt for an item in a trade")
end)

Case("the replace prompt can have a different name", { double = true }, function()
  OpenEnchant()
  eq(Fake.Place(Fake.Replace("REPLACE_TRADESKILL_ENCHANT")), ON, "the prompt of a profession")
  Fake.prompts[1]:Hide()
  Fake.Frame()
  eq(Fake.Place(Fake.Replace("NEW_NAME_WITH_THE_REPLACE_TEXT")), ON, "a prompt with the replace text")
end)

Case("the add-on moves a prompt one time, and does no work with the window closed", nil, function()
  Fake.Loaded("Runed")
  Fake.LoadProfessions()
  for _ = 1, 5 do Fake.Frame() end
  eq(Fake.finds, 0, "reads of the list of prompts with the window closed")
  Fake.Select("Enchant")
  local prompt = Fake.Replace()
  prompt:ClearAllPoints()
  prompt:SetPoint("TOP", "a place the player gave it", "TOP", 0, 0)
  for _ = 1, 5 do Fake.Frame() end
  eq(#prompt.points, 1, "the add-on does not move the prompt a second time")
  eq(prompt.points[1][2], "a place the player gave it", "the prompt stays where it is")
  prompt:Hide()
  Fake.Frame()
  eq(Fake.Place(Fake.Replace()), BELOW, "place of the next prompt")
end)

Case("/runed prints the state", { double = true }, function()
  SlashCmdList.RUNED()
  eq(Fake.chat[1], TAG .. "box not made, double-click on, last prompt none.", "before the window loads")
  OpenEnchant()
  Fake.ClickBox()
  Fake.Replace()
  Fake.Show("DELETE_ITEM", DELETE_TEXT)
  Fake.chat = {}
  SlashCmdList.RUNED()
  eq(table.concat(Fake.chat, "\n"), table.concat({
    TAG .. "box visible, double-click off, last prompt below the button.",
    TAG .. "prompt REPLACE_ENCHANT: the replace prompt.",
    TAG .. "prompt DELETE_ITEM: not the replace prompt.",
  }, "\n"), "with two prompts open")
end)

Case("a client with no list of its prompts gives no move and no error", { double = true }, function()
  OpenEnchant()
  Fake.RemoveList()
  eq(Fake.Place(Fake.Replace()), TOP, "place of the prompt")
  Fake.chat = {}
  SlashCmdList.RUNED()
  eq(Fake.chat[2], TAG .. "this client has no list of its prompts.", "/runed")
end)

Case("the add-on does nothing while the profession window does not show an enchant", { double = true }, function()
  Fake.Loaded("Runed")
  eq(Fake.Place(Fake.Replace()), TOP, "prompt before the game loads the window")
  Fake.LoadProfessions()
  eq(Fake.Place(Fake.Replace()), TOP, "prompt with the window closed")
  Fake.Select("Create")
  eq(Fake.Box():IsVisible(), false, "box on a recipe that is not an enchant")
  eq(Fake.Place(Fake.Replace()), TOP, "prompt on a recipe that is not an enchant")
  Fake.Select("Enchant")
  Fake.button:Hide()
  eq(Fake.Place(Fake.Replace()), TOP, "prompt with the Enchant button hidden")
end)

Case("a prompt with no Yes button in the expected place moves with no offset", { double = true }, function()
  OpenEnchant()
  Fake.noYes = true
  eq(Fake.Place(Fake.Replace()), "CENTER at CENTER of the Enchant button, 0, 0", "place of the prompt")
end)

Case("a profession window with no Enchant button in the expected place gives no box and no error", nil, function()
  Fake.Loaded("Runed")
  Fake.LoadProfessions(true)
  eq(Fake.Box(), nil, "box")
  eq(Fake.Place(Fake.Replace()), TOP, "place of the prompt")
end)

Case("the box waits for the saved state of this add-on", { double = true }, function()
  eq(Fake.Box(), nil, "box before this add-on has its saved state")
  Fake.Loaded("Runed")
  eq(Fake.Box().checked, true, "box after this add-on has its saved state")
end, true)
