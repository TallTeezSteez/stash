<img src="assets/Stash%20logo.png" width="72" alt="">

# Stash

Everything you copy, one key away. Stash keeps a searchable history of the text, links, pictures and files you copy, and pastes them back where you were.

<img src="assets/Stash.png" width="840" alt="Stash in its dark and its light theme: a search box on top, buttons for text, links, images, files and pinned clips, and a list of clips with an icon, the app each came from and when.">

- Press **Win + V**, type a few letters, hit **Enter**. The clip goes straight into the app you were using.
- **Ctrl + 1** to **Ctrl + 0** paste the first ten clips.
- Show only text, links, images, files or pinned clips.
- Every clip says what it is, which app it came from and when. Pictures and colors are shown as they are.
- Finds screenshots by the words in them. They are read on your own computer.
- Pin clips to the top, put them in groups, or give one a key of its own.
- Dark and light, 29 languages, and sizes from 75% to 300%.

Windows 10 and 11, macOS and Linux. No account.

## Private

- Your history stays on your own disk. It is not encrypted there, so anybody who can open your files can read it.
- Copies that a password manager marks as private are not saved. On Windows, neither is anything copied in 1Password, Bitwarden or KeePass.
- Stash doesn't go online. Sending clips to your other computers is there if you want it, and off until you set it up.

## Get it

Download the installer from the newest [release](../../releases/latest), if there is one, or build it (below).

Windows may say it doesn't know the app: click **More info**, then **Run anyway**. On a Mac, open **System Settings > Privacy & Security** and click **Open Anyway**, then allow **Accessibility** so it can paste for you.

**Win + V** belongs to Windows' own clipboard history until you turn that off. **Ctrl + Alt + V** opens Stash either way. On macOS and Linux it is **Ctrl + `**.

**Coming from Ditto?** Click **…**, then **Options > Database > Import Ditto Database**. It brings your clips, groups and keys.

## Build it

Install [Rust](https://rustup.rs) and, on Windows, the C++ build tools it asks for. Then:

```
cargo build -p stash --release --features tauri/custom-protocol
```

The app is `target/release/stash`. How the code is laid out, and the rules for coding agents: [AGENTS.md](AGENTS.md). What changed: [CHANGELOG.md](CHANGELOG.md).

## Credit

Stash is a redesign of [Ditto-RS](https://github.com/krynv/ditto-rs) by its contributors, who did the hard part: nearly everything under the hood is theirs, and their history is kept in this repo. Ditto-RS re-creates [Ditto](https://github.com/sabrogden/Ditto), the Windows clipboard manager by Scott Brogden and contributors. The translations are by Ditto's translators, with the rest filled in by machine.

## License

[GPL-3.0](LICENSE), like Ditto-RS and Ditto. Free to use, change and share, as long as what you share stays open under the same license.
