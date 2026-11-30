-- The pure functions of Core.lua.

local H = dofile("tests/helpers.lua")
local eq = H.eq
local Core = H.Load({ "Core.lua" }).Core

-- Double: only a table with `double` set to true is on.
eq(Core.Double({ double = true }), true, "on")
eq(Core.Double({ double = false }), false, "off")
eq(Core.Double({}), false, "no value")
eq(Core.Double({ double = "yes" }), false, "a value that is not a boolean")
eq(Core.Double(nil), false, "no saved state")
eq(Core.Double("true"), false, "a saved state with a wrong shape")

-- IsPrompt: by the name, or by the text.
local TEXT = 'Do you want to replace "%s" with "%s"?'
eq(Core.IsPrompt("REPLACE_ENCHANT", TEXT, TEXT), true, "the replace prompt")
eq(Core.IsPrompt("REPLACE_TRADESKILL_ENCHANT", nil, TEXT), true, "the replace prompt of a profession, with no text")
eq(Core.IsPrompt("OTHER_NAME", TEXT, TEXT), true, "a prompt with a different name and the replace text")
eq(Core.IsPrompt("TRADE_REPLACE_ENCHANT", TEXT, TEXT), false, "the prompt for an item in a trade")
eq(Core.IsPrompt("DELETE_ITEM", "Destroy %s?", TEXT), false, "a different prompt")
eq(Core.IsPrompt("DELETE_ITEM", false, TEXT), false, "a different prompt with no text")
eq(Core.IsPrompt("DELETE_ITEM", nil, nil), false, "no texts")
eq(Core.IsPrompt(nil, nil, TEXT), false, "a prompt with no name")

-- Offset.
eq(Core.Offset(500, 400), 100, "a Yes button to the left of the centre")
eq(Core.Offset(500, 560), -60, "a Yes button to the right of the centre")
eq(Core.Offset(500, nil), 0, "no Yes button")
eq(Core.Offset(nil, 400), 0, "a prompt with no position")
eq(Core.Offset(500, false), 0, "a Yes button with a wrong shape")
