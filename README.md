# Runed

A World of Warcraft add-on for the **WoW Forever** client. It makes enchanting faster: less mouse travel for each enchant that replaces an old one.

## What it does

When you enchant an item that has an enchant, the game asks "Do you want to replace ...?" in a prompt at the top of the screen. The Enchant button is at the bottom of the profession window.

- **Prompt at the button.** The prompt opens with its **Yes** button directly below the Enchant button. If there is no room, the prompt stays on the screen.
- **Double-click box.** A box next to the Enchant button. With the box on, the prompt opens with its **Yes** button on the Enchant button: click two times in the same place to replace an enchant. The box is off until you set it, and the game keeps your choice.
- **Only for enchants from the profession window.** The box shows only while the button has the text "Enchant". At other times the add-on does nothing.

`/runed` prints the state of the add-on in chat: the box, the last action, and the prompts that are open. Use it to find a fault.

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

While the box is visible, the add-on looks each frame at the prompts that the game shows (`StaticPopup_ForEachShownDialog`). It finds the replace prompt by its name or its text, and moves it one time:

- box on: a new anchor for the prompt, with its Yes button on the Enchant button (`ProfessionsFrame.CraftingPage.CreateButton`);
- box off: a new anchor for the prompt, with its Yes button below the Enchant button.

The add-on does not accept the prompt. The game blocks that call from an add-on ("Interface action failed because of an AddOn"): only your click can accept.

The game loads its profession window on demand, so the add-on makes the box when that window loads.

## Limits

- **No automatic accept.** The game does not let an add-on accept the prompt.
- **An item from your bags.** While the profession window shows an enchant, a prompt to replace an enchant from another source, such as a weapon oil, moves too.
- **English text.** The label and the tooltip of the box are in English.
- **Client.** The frame names are from build 1.60.1.71139. If a patch moves them, the add-on shows no box and does nothing.

## Files

| File | Purpose |
| --- | --- |
| `Runed.toc` | The add-on manifest. |
| `Core.lua` | The pure core: the state of the box, the decision for a prompt, the offset of the prompt. It does not touch the game API. |
| `Runed.lua` | The edges: makes the box, and moves the prompt. |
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
- **Keep the hot path lean.** The `OnUpdate` script is on the box, so it runs only while the profession window shows an enchant. A frame with no new prompt reads one short list and makes no garbage.
- **Validate at the boundary.** A saved state or a frame with a wrong shape gives no action and no error.
- **Write less code.** No libraries and no options window.
- **Prove it works.** Tests check what a player sees, and each test can fail.

## Legal

The code has the MIT license. World of Warcraft and its data are the property of Blizzard Entertainment. This add-on is not affiliated with Blizzard Entertainment.
