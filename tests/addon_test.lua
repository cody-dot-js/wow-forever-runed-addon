-- Runs the full add-on on a fake game API and checks what a player sees:
-- the box next to the Enchant button, and where a prompt opens.

local H = dofile("tests/helpers.lua")
local Fake = dofile("tests/fake_game.lua")
local eq = H.eq

local ENCHANT, BUYOUT = "REPLACE_ENCHANT", "BUYOUT_AUCTION"
local INVITE_TEXT = "%s invites you to a group."
local TOP, BELOW, AT = "top of the screen", "0, -30", "0, 0"
local TAG = "|cff66ccffRuned|r: "

--- Runs one case in a fresh game: installs the fake with the saved state
--- `saved`, and loads the add-on. With `options.early`, the game loaded its
--- profession window before this add-on has its saved state.
local function Case(name, saved, body, options)
  Fake.Install(saved, options)
  local ok, message = xpcall(function()
    H.Load(H.TocFiles())
    if options and options.early then Fake.LoadProfessions() end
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

--- Finishes the load of the add-on, loads the auction house, and opens it.
local function OpenAuction(global)
  Fake.Loaded("Runed")
  Fake.LoadAuction(global)
  Fake.auction.shown = true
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

-- Each case below runs with the two triggers, and with only the frame check.
for _, options in ipairs({ {}, { noSignal = true } }) do
  local with = options.noSignal and " (frame check only)" or ""

  Case("the enchant prompt opens with its accept button below the cursor" .. with, nil, function()
    OpenEnchant()
    local prompt = Fake.Open(ENCHANT)
    eq(Fake.Place(prompt), BELOW, "place of the accept button from the cursor")
    eq(prompt.clamped, true, "the prompt stays on the screen")
    eq(prompt.shown, true, "the prompt stays open: only the player can accept it")
  end, options)

  Case("with the box on, the enchant prompt opens with its accept button at the cursor" .. with, nil, function()
    OpenEnchant()
    Fake.ClickBox()
    eq(RunedDB.double, true, "saved state after a click on the box")
    local prompt = Fake.Open(ENCHANT)
    eq(Fake.Place(prompt), AT, "place of the accept button from the cursor")
    prompt:Hide()
    Fake.Frame()
    Fake.ClickBox()
    eq(RunedDB.double, false, "saved state after a second click on the box")
    eq(Fake.Place(Fake.Open(ENCHANT)), BELOW, "place for the next prompt")
  end, options)

  Case("the auction house prompts open below the cursor, with no double-click" .. with, { double = true }, function()
    OpenEnchant()
    Fake.LoadAuction()
    Fake.auction.shown = true
    for _, which in ipairs({ BUYOUT, "BID_AUCTION", "CANCEL_AUCTION" }) do
      local prompt = Fake.Open(which)
      eq(Fake.Place(prompt), BELOW, "place of the accept button of " .. which)
      prompt:Hide()
      Fake.Frame()
    end
  end, options)

  Case("the cursor and the scale of the interface give the place" .. with, nil, function()
    OpenAuction()
    Fake.cursor, Fake.scale = { 1200, 900 }, 0.5
    local prompt = Fake.Open(BUYOUT)
    eq(Fake.Place(prompt), BELOW, "place of the accept button from the cursor")
    eq(prompt.points[1][4], 2400 + 100, "x of the prompt: the cursor in units, and the offset of the button")
    eq(prompt.points[1][5], 1800 - 30 + 20, "y of the prompt")
  end, options)

  Case("a prompt that is not on the list stays as it is" .. with, { double = true }, function()
    OpenEnchant()
    Fake.LoadAuction()
    Fake.auction.shown = true
    local invite = Fake.Open("PARTY_INVITE", INVITE_TEXT)
    local trade = Fake.Open("TRADE_REPLACE_ENCHANT", REPLACE_ENCHANT)
    Fake.Open(BUYOUT)
    eq(Fake.Place(invite), TOP, "place of an invite")
    eq(Fake.Place(trade), TOP, "place of the prompt for an item in a trade")
  end, options)

  Case("a prompt with a different name is found by its text" .. with, nil, function()
    OpenAuction()
    eq(Fake.Place(Fake.Open("NEW_NAME", BUYOUT_AUCTION_CONFIRMATION)), BELOW, "a prompt with the buyout text")
  end, options)

  Case("the newer auction house window works too" .. with, nil, function()
    OpenAuction("AuctionHouseFrame")
    eq(Fake.Place(Fake.Open(BUYOUT)), BELOW, "place of the accept button")
  end, options)
end

Case("with the signal of the game, a listed prompt moves with no window of the add-on open", nil, function()
  Fake.Loaded("Runed")
  eq(Fake.Place(Fake.Show(BUYOUT)), BELOW, "place before a frame goes by")
  eq(Fake.Place(Fake.Open(ENCHANT)), BELOW, "an enchant from an item in your bags")
  eq(Fake.finds, 0, "reads of the list of prompts")
end)

Case("with the signal of the game, the move runs again after the game sets the size", nil, function()
  OpenAuction()
  local prompt = Fake.Show(BUYOUT)
  local yes = prompt.GetButton1()
  yes.centre, yes.centreY = 420, 270 -- the game moved the button in the prompt
  Fake.cursor = { 0, 0 }             -- and the player moved the mouse
  Fake.Frame()
  Fake.cursor = { 800, 400 }
  eq(Fake.Place(prompt), BELOW, "place of the accept button from the cursor at the click")
  local moves = Fake.moves
  for _ = 1, 5 do Fake.Frame() end
  eq(Fake.moves, moves, "moves in the next frames")
end)

Case("without the signal, a prompt moves only while a window of the add-on is open", nil, function()
  Fake.Loaded("Runed")
  eq(Fake.Place(Fake.Open(BUYOUT)), TOP, "prompt before the game loads a window")
  Fake.LoadProfessions()
  Fake.LoadAuction()
  eq(Fake.Place(Fake.Open(BUYOUT)), TOP, "prompt with the windows closed")
  Fake.prompts = {}
  Fake.Select("Create")
  eq(Fake.Box():IsVisible(), false, "box on a recipe that is not an enchant")
  eq(Fake.Place(Fake.Open(ENCHANT)), TOP, "prompt on a recipe that is not an enchant")
  for _ = 1, 5 do Fake.Frame() end
  eq(Fake.finds, 0, "reads of the list of prompts")
end, { noSignal = true })

Case("the frame check moves a prompt one time", nil, function()
  OpenAuction()
  Fake.Loaded("Blizzard_Other")
  local checks = 0
  for _, frame in ipairs(Fake.created) do checks = checks + (frame.parent == Fake.auction and 1 or 0) end
  eq(checks, 1, "frames on the auction house after one more add-on loads")
  local prompt = Fake.Open(BUYOUT)
  prompt:ClearAllPoints()
  prompt:SetPoint("TOP", "a place the player gave it", "TOP", 0, 0)
  for _ = 1, 5 do Fake.Frame() end
  eq(prompt.points[1][2], "a place the player gave it", "the prompt stays where it is")
  prompt:Hide()
  Fake.Frame()
  eq(Fake.Place(Fake.Open(BUYOUT)), BELOW, "place of the next prompt")
end, { noSignal = true })

Case("a client with no texts of the prompts finds them by name", nil, function()
  OpenAuction()
  eq(Fake.Place(Fake.Open(BUYOUT)), BELOW, "the buyout prompt")
  eq(Fake.Place(Fake.Open("NEW_NAME", "Buyout auction for:")), TOP, "a prompt with a different name")
end, { noTexts = true })

Case("/runed prints the state", { double = true }, function()
  Fake.Loaded("Runed")
  SlashCmdList.RUNED()
  eq(Fake.chat[1], TAG .. "box not made, double-click on, signal of the game found, auction house check not ready.", "before a window loads")
  eq(Fake.chat[2], TAG .. "last prompt: none.", "before a prompt")
  Fake.LoadProfessions()
  Fake.Select("Enchant")
  Fake.LoadAuction()
  Fake.Open(ENCHANT)
  Fake.Open("PARTY_INVITE", INVITE_TEXT)
  Fake.chat = {}
  SlashCmdList.RUNED()
  eq(table.concat(Fake.chat, "\n"), table.concat({
    TAG .. "box visible, double-click on, signal of the game found, auction house check ready.",
    TAG .. "last prompt: enchant, at the cursor, by the signal of the game.",
    TAG .. "open prompt REPLACE_ENCHANT: enchant.",
    TAG .. "open prompt PARTY_INVITE: not moved.",
  }, "\n"), "with two prompts open")
end)

Case("/runed names the frame check when the client has no signal", nil, function()
  OpenAuction()
  Fake.Open(BUYOUT)
  SlashCmdList.RUNED()
  eq(Fake.chat[1], TAG .. "box not made, double-click off, signal of the game not found, auction house check ready.", "state")
  eq(Fake.chat[2], TAG .. "last prompt: auction, below the cursor, by the frame check.", "last prompt")
end, { noSignal = true })

Case("a client with no list of its prompts and no signal gives no move and no error", nil, function()
  OpenAuction()
  Fake.RemoveList()
  eq(Fake.Place(Fake.Open(BUYOUT)), TOP, "place of the prompt")
  SlashCmdList.RUNED()
  eq(Fake.chat[3], TAG .. "this client has no list of its prompts.", "/runed")
end, { noSignal = true })

Case("a prompt with no accept button in the expected place opens with its centre below the cursor", nil, function()
  OpenAuction()
  Fake.noYes = true
  eq(Fake.Place(Fake.Open(BUYOUT)), BELOW, "place of the centre of the prompt")
end)

Case("a profession window with no Enchant button in the expected place gives no box and no error", nil, function()
  Fake.Loaded("Runed")
  Fake.LoadProfessions(true)
  eq(Fake.Box(), nil, "box")
  eq(Fake.Place(Fake.Open(ENCHANT)), BELOW, "place of the prompt")
end)

Case("the box waits for the saved state of this add-on", { double = true }, function()
  eq(Fake.Box(), nil, "box before this add-on has its saved state")
  Fake.Loaded("Runed")
  eq(Fake.Box().checked, true, "box after this add-on has its saved state")
end, { early = true })
