-- Runed: the pure core.
--
-- Each function here gives the same result for the same arguments. No function
-- reads the game API, a frame, or saved state, so tests/core_test.lua can call
-- them without the game. Runed.lua holds all effects.

local _, ns = ...

local Core = {}
ns.Core = Core

--- The prompts of the game that this add-on moves, by name: the kind of
--- each. "enchant" asks to replace an enchant on your own item. "auction"
--- asks to confirm a buyout, a bid, or a cancel at the auction house.
Core.KINDS = {
  REPLACE_ENCHANT = "enchant",
  REPLACE_TRADESKILL_ENCHANT = "enchant",
  BUYOUT_AUCTION = "auction",
  BID_AUCTION = "auction",
  CANCEL_AUCTION = "auction",
}

--- The kind of a prompt of the game, or nil for a prompt that this add-on
--- does not move. `which` is the name of the prompt and `text` its text
--- before the game puts values in. `texts` gives the kind for a text, for a
--- client that has a different name for a prompt. The prompt for an item in a
--- trade has the text of the replace prompt, and is not moved.
function Core.Kind(which, text, texts)
  if which == "TRADE_REPLACE_ENCHANT" then return nil end
  return Core.KINDS[which] or type(text) == "string" and texts[text] or nil
end

--- How far below the cursor the accept button of a prompt opens. The cursor
--- is on the button that you clicked, so the accept button is then below
--- that button.
Core.DROP = 30

--- The drop for a prompt: 0 puts the accept button at the cursor, for a
--- second click in the same place. That is only for an enchant, with
--- "Double-click" on (`double`) while the profession window shows an enchant
--- (`enchanting`).
function Core.Drop(kind, enchanting, double)
  return kind == "enchant" and enchanting and double and 0 or Core.DROP
end

--- True if the saved state `db` has "Double-click" on. A state with a wrong
--- shape is off.
function Core.Double(db)
  return type(db) == "table" and db.double == true
end

--- The offset of a prompt from an anchor that puts its Yes button at the
--- anchor, on one axis. The arguments are the centres of the prompt and of
--- its Yes button on that axis. With a centre that is not known, the offset
--- is 0.
function Core.Offset(promptCentre, yesCentre)
  if type(promptCentre) ~= "number" or type(yesCentre) ~= "number" then return 0 end
  return promptCentre - yesCentre
end
