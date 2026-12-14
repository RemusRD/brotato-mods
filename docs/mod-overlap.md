# Which mods change the same method?

When a menu stops working with two mods enabled, start with the methods they
both change. This standalone Python 3.10+ tool runs offline. It reads source
files without executing scripts, extracting archives or requiring the game.

From the repository root, pass unpacked directories or individual mod ZIPs.
Use `py -3` in place of `python3` on Windows if needed.

```sh
python3 scripts/mod_overlap.py mods-unpacked
python3 scripts/mod_overlap.py A.zip B.zip --json > report.json
python3 scripts/mod_overlap.py my-mod other-mod --fail-on-shared
```

A directory is searched recursively for manifest.json files. Pass ZIPs explicitly.
The containing folder is the mod ID, including for ZIPs. Use distinct folder names.
A root-level ZIP manifest has no ID and is rejected. Manifest contents are not
validated. Use trusted inputs of reasonable size. Each UTF-8 script is limited
to 4 MiB. There is no aggregate archive limit.

## Reading the result

```text
Mods: 2 | Extensions: 2 | Shared targets: 1. Static hints only.
res://shop.gd show_item
  A/shop.gd show_item:2
  B/shop.gd show_item:2
```

Open line 2 in each file. Check whether each implementation calls its parent,
what it does before and after that call, and whether both changes survive
in each supported load order. Test each mod alone before testing the pair.
Different methods on a shared target are listed separately from shared methods.

The scanner matches literal top-level GDScript extends paths of the form
`res://…gd` and top-level function names. It cannot determine registration,
conditional loading, parent calls, dynamic hooks, class-name inheritance or
runtime compatibility. Unused scripts may appear. A clean run cannot prove
compatibility.

Exit 0 means the scan completed. With `--fail-on-shared`, exit 1 means at
least two mods declare the same method on a shared target. Exit 2 indicates
an input or usage error. JSON includes relative file names and one-based
line numbers for shared methods. Review file names before posting reports.

## Reproduce the public sample

Run these commands from the repository root in a fresh checkout. Git downloads
the sources into a temporary directory. The scanner does not run them.

```sh
set -eu
sample=$(mktemp -d)
fetch_mod() {
  git clone --filter=blob:none --quiet --no-checkout "https://github.com/$1.git" "$sample/$2"
  git -C "$sample/$2" sparse-checkout set --no-cone '*.gd' 'manifest.json'
  git -C "$sample/$2" checkout --quiet --detach "$3"
}
fetch_mod BrotatoMods/Brotato-Mod-Options options da8caf3b2a03db70e975de287fa39362bb941911
fetch_mod boardengineer/Brotato-Rainbow-Crate crate 54d1bd4fb4f1204bbd18da6318a24cae07474ccd
fetch_mod boardengineer/Brotatogether together 4d1faf828a0612b3c2ee9fbbc32a09b8736f64f7
fetch_mod HelpFreedom/brotato-coop-bot-partner bot 515ac62234a40212817c82c130dda188a8d73e7a
python3 scripts/mod_overlap.py packages/remus-utils "$sample"
```

With RemusRD-Utils 0.1.0, five mods yield 36 literal script extensions.
Five targets have multiple owners. Four share method names.

| Target file | Shared names |
| --- | --- |
| player_movement_behavior.gd | get_movement |
| main.gd | None |
| pause_menu.gd | _ready |
| character_selection.gd | _ready |
| weapon_selection.gd | _on_element_focused, _ready |

These are source observations only. The sample makes no claim that these
versions are intended to run together or that a bug exists in any mod.

## Help improve detection

Run `python3 -m unittest discover -s tests -v`. For a false positive or
missed case, open an issue with Python version, expected and actual output,
and a minimal original example. Keep private paths, game files and third-party
source out of reports.
