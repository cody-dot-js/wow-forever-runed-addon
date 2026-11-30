-- Runed: the pure core.
--
-- Each function here gives the same result for the same arguments. No function
-- reads the game API, a frame, or saved state, so tests/core_test.lua can call
-- them without the game. Runed.lua holds all effects.

local _, ns = ...

local Core = {}
ns.Core = Core

--- The names of the prompts of the game that ask to replace an enchant on
--- your own item.
Core.NAMES = { "REPLACE_ENCHANT", "REPLACE_TRADESKILL_ENCHANT" }

--- True if a prompt of the game asks to replace an enchant on your own item.
--- `which` is the name of the prompt, `text` its text before the game puts
--- the enchants in, and `replaceText` that text for a replace prompt. The
--- prompt for an item in a trade has the same text, and is not one.
function Core.IsPrompt(which, text, replaceText)
  if which == "TRADE_REPLACE_ENCHANT" then return false end
  for _, name in ipairs(Core.NAMES) do
    if which == name then return true end
  end
  return type(text) == "string" and text == replaceText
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
