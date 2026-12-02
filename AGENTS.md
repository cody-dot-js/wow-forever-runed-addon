# Agent guide

Runed is a World of Warcraft add-on for the WoW Forever client (`_forever_`, interface 16001). [README.md](README.md) describes the features and the files.

## Install it for a user

1. Find the game folder. Defaults:
   - macOS: `/Applications/World of Warcraft`
   - Windows: `C:\Program Files (x86)\World of Warcraft`
   If it is not there, ask the user for the path. Do not search the full disk.
2. Make sure that `<game>/_forever_` exists. If it does not, stop and tell the user: this add-on is only for WoW Forever.
3. Look at `<game>/_forever_/Interface/AddOns/Runed`.
   - It does not exist: `git clone --depth 1 https://github.com/cody-dot-js/wow-forever-runed-addon.git "<game>/_forever_/Interface/AddOns/Runed"`
   - It is a git clone of this repository: `git -C "<that folder>" pull --ff-only`
   - It is something else: stop and ask the user. Do not delete it.
4. Make sure that `<game>/_forever_/Interface/AddOns/Runed/Runed.toc` exists. The folder name must be `Runed`.
5. Tell the user to start the game again and to enable **Runed** in the add-on list. A `/reload` does not find a new add-on. You cannot do this step.

On macOS and Linux, `./install.sh ["<game>"]` does steps 2 to 4.

Do not change other add-ons, the `WTF` folder, or game files.

## Change the code

Read [README.md](README.md) first: **How it works** and **Design rules**.

- Put logic in `Core.lua` as a pure function, and add its cases to `tests/core_test.lua`. `Runed.lua` only reads the game API, owns the box, and acts on the prompt.
- A change that a player sees gets a check in `tests/addon_test.lua`, through the fake game API. If the add-on calls a new game API, add it to `tests/fake_game.lua`.
- Run `luajit tests/run.lua` after each change. Each file must print `ok`.
- A new test must be able to fail: break the code, see the test fail, then restore the code.
- Move only the prompts in `Core.KINDS`. Add a prompt there only if the player opens it with a click. Never add a prompt that another player or the game can open, such as an invite, a duel, or a trade: below the cursor it can get a click by accident.
- Do not accept the prompt from the add-on (`StaticPopup_OnClick`, `C_Item.ReplaceEnchant`): the game blocks it and the enchant fails. Only move the prompt.
- "Double-click" is off until the player sets the box. Do not change this default.
- Keep each `OnUpdate` script on a child of its window, so that it stops with the window. A hook on `StaticPopup_Show` does not run for these prompts on this client.
- Do not write to a field of a frame of the game, and do not change a CVar.
- The source of the game UI for a client build is on wago.tools (search `Blizzard_Professions` and `Blizzard_StaticPopup` in the files of the build). Read it before you change how the button or the prompt is found.
- A new add-on file goes in `Runed.toc` and in the file list in `tools/package.sh`. A new file that is not for the game goes in `.gitattributes`.
- Run `tools/package.sh` after a commit that adds or removes a file.
- You cannot run the game. Tell the user which behaviour is not tested in the game.
- Do not copy code from other add-ons.
- Do not push a tag or publish a release unless the user tells you to.
