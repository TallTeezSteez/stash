# Stash

A clipboard history for Windows, macOS and Linux: Rust and Tauri, with a plain HTML, CSS and JavaScript interface. A redesign of Ditto-RS, which re-creates Ditto.

## Where things are

- `ui/` is the interface, with no build step and no packages. `index.html`, `popup.js` and `popup.css` are the main window, `settings.*` the options, `common.css` the colors of both themes, `window_look.*` its window options and Ditto's theme files.
- `app/` is the Tauri app: windows, tray, hot keys, capture and paste.
- `crates/ditto-core/` is what works the same everywhere: history (SQLite), search, settings. `Settings::fresh` holds what a new user starts with. `crates/ditto-platform/` is what each system does its own way.
- `tools/preview/build.sh` makes the main window open in a web browser with sample clips. Use it to look at every change to `ui/`, in dark and light.

## Working on it

- Pull the newest `main` first. The owner works from several computers.
- Every change: a branch, a pull request, wait for the checks, then merge it for the owner. He doesn't go to GitHub himself.
- Tests: `cargo test --workspace`, `node --test tests/ui/`, and `cargo clippy --workspace --all-targets -- -D warnings`.
- For a new version, change it in `Cargo.toml` and `app/tauri.conf.json`, and add a line to `CHANGELOG.md`. Then run the Release workflow. Only release what passed the tests.
- A new text in the interface goes through `t()`, needs a line in each of the 28 files in `tools/i18n/machine/`, and then `python3 -I tools/i18n_extract.py` and `python3 -I tools/i18n_convert.py --prune`.
- After changing `tools/make_icons.py`: `python3 -I tools/make_icons.py app/icons`.

## Rules

- It sees everything the owner copies. Never write the text of a clip to a log, never send one anywhere but to the computers he named, and never save what an app marks as private.
- No network calls beyond "Send To". No analytics.
- Settings and histories from an older version must keep working. Ask before any change to the database.
- It stays GPL-3.0, with the credit to Ditto-RS and Ditto in the README and on the About page.
- Ditto's own files must keep working: its themes, exported clips, scripts and its way of sending clips. That is why some code keeps the name Ditto.
- No secrets and nothing personal in code, commits or sample clips. Write "the owner", never a name.
- Plain words in anything the owner sees.
