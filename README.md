# Runed

A World of Warcraft add-on for the **WoW Forever** client. A confirm prompt opens next to the button that you clicked, not at the top of the screen.

## What it does

The game shows each confirm prompt at the top of the screen. The button that you clicked can be far from it: Enchant at the bottom of the profession window, Buyout at the bottom of the auction house.

- **Prompt at the button.** The prompt opens with its accept button directly below the cursor. The cursor is still on the button that you clicked. If there is no room, the prompt stays on the screen.
- **Which prompts.** The prompt to replace an enchant, and the buyout, bid, and cancel prompts of the auction house. Other prompts, such as an invite or a duel, stay at the top: a prompt that opens below the cursor can get a click by accident.
- **Double-click box.** A box next to the Enchant button. With the box on, the enchant prompt opens with its **Yes** button at the cursor: click two times in the same place to replace an enchant. The box is off until you set it, and the game keeps your choice. The auction house has no double-click.

`/runed` prints the state of the add-on in chat: the box, the last prompt that it moved, and the prompts that are open. Use it to find a fault.

## Install

The add-on folder must have the name `Runed`.

### With the script (macOS, Linux)

```sh
curl -fsSL https://raw.githubusercontent.com/cody-dot-js/wow-forever-runed-addon/main/install.sh | sh
```

If the game is not in `/Applications/World of Warcraft`, clone the repository and give the path:

```sh
./install.sh "/path/to/World of Warcraft"
```

Run the script again to update.

### With git

macOS:

```sh
git clone https://github.com/cody-dot-js/wow-forever-runed-addon.git \
  "/Applications/World of Warcraft/_forever_/Interface/AddOns/Runed"
```

Windows (PowerShell):

```powershell
git clone https://github.com/cody-dot-js/wow-forever-runed-addon.git `
  "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\Runed"
```

To update, run `git pull` in that folder.

### By hand

1. On GitHub, select **Code**, then **Download ZIP**.
2. Extract the ZIP.
3. Rename the folder from `wow-forever-runed-addon-main` to `Runed`.
4. Move it into `World of Warcraft/_forever_/Interface/AddOns/`.

### Then

1. Start the game again. A `/reload` does not find a new add-on.
2. In the add-on list, enable **Runed**.
3. Open Enchanting and select an enchant.

Coding agents: see [AGENTS.md](AGENTS.md).

## How it works

`Core.KINDS` lists the prompts by name. A client with a different name for a prompt is found by the text of the prompt.

Two triggers find a prompt:

- The game tells when a prompt opens (`PopupEventManager`, `PopupOpened`). This costs nothing while no prompt opens.
- A frame check reads the open prompts (`StaticPopup_ForEachShownDialog`) each frame, but only while the profession window shows an enchant or the auction house is open. It moves a prompt that the first trigger did not move.

The add-on then sets one anchor on the prompt, from the cursor position and the place of the accept button in the prompt.

The add-on does not accept a prompt. The game blocks that call from an add-on ("Interface action failed because of an AddOn"): only your click can accept.

## Limits

- **No automatic accept.** The game does not let an add-on accept a prompt.
- **Prompts of other add-ons.** Only prompts of the game move. A window that an add-on draws for a purchase stays where it is.
- **English text.** The label and the tooltip of the box are in English.
- **Client.** The frame names are from build 1.60.1.71139. If a patch moves them, the add-on shows no box and does nothing.

## Files

| File | Purpose |
| --- | --- |
| `Runed.toc` | The add-on manifest. |
| `Core.lua` | The pure core: the list of prompts, the state of the box, the place of a prompt. It does not touch the game API. |
| `Runed.lua` | The edges: makes the box, finds a prompt, and moves it. |
| `tools/package.sh` | Builds and validates the release zip. |
| `tests/` | The tests. Not part of the release zip. |

## Tests

```sh
luajit tests/run.lua
```

This needs [LuaJIT](https://luajit.org/) or Lua 5.1.

| File | What it proves |
| --- | --- |
| `tests/core_test.lua` | The pure functions give correct results. |
| `tests/addon_test.lua` | The full add-on runs on a fake game API (`tests/fake_game.lua`). It checks the box, the place of the prompt, and that other prompts stay as they are. |

The fake game API uses strict globals: a read or a write of an undefined global is an error. An unknown frame method is an error too.

The tests cannot prove that the real game has the button and the prompt in the expected place. A check in the game is still necessary.

CI runs the tests and builds the release zip for each push.

## Release

```sh
tools/package.sh
```

This writes `dist/Runed-<version>.zip` from the last commit. To publish a release, set `## Version:` in `Runed.toc`, commit, and push a tag `v<version>`.

## Design rules

- **Pure core, effects at the edges.** Decisions are in `Core.lua` as functions of their arguments. `Runed.lua` calls them.
- **Reuse before you build.** The prompt, its buttons, and the checkbox template are the game's own.
- **Keep the hot path lean.** With no window open, the add-on runs only when a prompt opens. The frame check is on a child of each window, so it stops with the window. A frame with no new prompt reads one short list and makes no garbage.
- **Validate at the boundary.** A saved state or a frame with a wrong shape gives no action and no error.
- **Write less code.** No libraries and no options window.
- **Prove it works.** Tests check what a player sees, and each test can fail.

## Legal

The code has the MIT license. World of Warcraft and its data are the property of Blizzard Entertainment. This add-on is not affiliated with Blizzard Entertainment.
