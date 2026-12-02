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

-- Kind: by the name, or by the text.
local TEXTS = { ['Do you want to replace "%s" with "%s"?'] = "enchant", ["Buyout auction for:"] = "auction" }
eq(Core.Kind("REPLACE_ENCHANT", nil, TEXTS), "enchant", "the replace prompt")
eq(Core.Kind("REPLACE_TRADESKILL_ENCHANT", nil, TEXTS), "enchant", "the replace prompt of a profession")
eq(Core.Kind("BUYOUT_AUCTION", nil, TEXTS), "auction", "the buyout prompt")
eq(Core.Kind("BID_AUCTION", nil, TEXTS), "auction", "the bid prompt")
eq(Core.Kind("CANCEL_AUCTION", nil, TEXTS), "auction", "the cancel prompt")
eq(Core.Kind("OTHER_NAME", "Buyout auction for:", TEXTS), "auction", "a different name with the buyout text")
eq(Core.Kind("OTHER_NAME", 'Do you want to replace "%s" with "%s"?', TEXTS), "enchant", "a different name with the replace text")
eq(Core.Kind("TRADE_REPLACE_ENCHANT", 'Do you want to replace "%s" with "%s"?', TEXTS), nil, "the prompt for an item in a trade")
eq(Core.Kind("PARTY_INVITE", "%s invites you to a group.", TEXTS), nil, "an invite")
eq(Core.Kind("DELETE_ITEM", false, TEXTS), nil, "a prompt with no text")
eq(Core.Kind(nil, nil, TEXTS), nil, "a prompt with no name")
eq(Core.Kind("BUYOUT_AUCTION", nil, {}), "auction", "a client with no texts")

-- Drop: 0 only for an enchant, at the Enchant button, with "Double-click" on.
eq(Core.Drop("enchant", true, true), 0, "an enchant with double-click")
eq(Core.Drop("enchant", true, false), 30, "an enchant with the box off")
eq(Core.Drop("enchant", false, true), 30, "an enchant from a different place")
eq(Core.Drop("auction", true, true), 30, "the auction house never gets a double-click")

-- Offset.
eq(Core.Offset(500, 400), 100, "a Yes button to the left of the centre")
eq(Core.Offset(500, 560), -60, "a Yes button to the right of the centre")
eq(Core.Offset(500, nil), 0, "no Yes button")
eq(Core.Offset(nil, 400), 0, "a prompt with no position")
eq(Core.Offset(500, false), 0, "a Yes button with a wrong shape")
