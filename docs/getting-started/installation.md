---
title: Installation
description: Install typstgen (and chartlet for diagrams), make the business-templates package available to Typst, and add the fonts.
order: 1
---

## In three steps

```sh
# 1. The compiler (typstgen embeds Typst; no separate typst binary needed)
cargo install typstgen --version 0.6.2 --locked

# 2. The package, from the tagged source release
git clone --branch templates-v0.6.0 https://github.com/casoon/typst-business-templates.git
cd typst-business-templates && ./scripts/install-package.sh

# 3. A check: rebuild the invoice demos
python3 examples/invoice-languages/build.py --output-dir /tmp/invoice-demos
```

After step 2, any project can `#import "@local/business-templates:0.6.0": invoice`; step 3 is
optional. `cargo install` needs [Rust and Cargo](https://rustup.rs/); without Rust, use the
[prebuilt binary](#without-rust-prebuilt-typstgen) below. Other install options are in
the [typstgen documentation](https://casoon.github.io/typstgen/). The version pair that this
package is checked with is recorded in `tool-versions.json`: **typstgen 0.6.2**, which provides
invoice configuration (`prepare-invoice`), profile checks, ZUGFeRD/Factur-X and the XRechnung/Peppol
writer (`e-invoice`). Plain-template documents also compile with typstgen 0.5.0.

See [Invoice configuration](../../guides/invoice-configuration/) and the
[eight PDF demos](../../../showcase/) for the practical path.

## Without Rust: prebuilt typstgen

From typstgen 0.6.3 on, each [release](https://github.com/casoon/typstgen/releases) carries
archives for macOS (Apple silicon, Intel), Linux (x86_64, aarch64; static musl builds) and
Windows (x86_64). Replace the version and target in the file name as needed:

```sh
v=0.6.3; t=aarch64-apple-darwin   # or x86_64-apple-darwin, x86_64-unknown-linux-musl, aarch64-unknown-linux-musl
curl -LO https://github.com/casoon/typstgen/releases/download/v$v/typstgen-$v-$t.tar.gz
curl -LO https://github.com/casoon/typstgen/releases/download/v$v/typstgen-$v-$t.tar.gz.sha256
shasum -a 256 -c typstgen-$v-$t.tar.gz.sha256
gh attestation verify typstgen-$v-$t.tar.gz --repo casoon/typstgen   # optional: build provenance
tar -xzf typstgen-$v-$t.tar.gz   # then put the typstgen binary on your PATH
```

Windows uses the `.zip` archive. If you have [cargo-binstall](https://github.com/cargo-bins/cargo-binstall),
`cargo binstall typstgen` fetches the same binary. Steps 2 and 3 above stay the same, and Rust is
not needed anywhere. The compatibility pin in `tool-versions.json` (0.6.2) is the version the
checks run with; 0.6.3 only adds the binaries and dependency updates.

## chartlet (optional)

Only needed if you draw [diagrams](../../guides/diagrams/):

```sh
cargo install chartlet
```

## The package

The package is the `templates/` folder of the repository (`templates/typst.toml`, entry point
`templates/lib.typ`). It is not on Typst Universe. `scripts/install-package.sh` (step 2 above)
copies it into the Typst package directory of your system as `local/business-templates/0.6.0`;
pass a directory to install somewhere else, for example `./scripts/install-package.sh ~/packages`
together with `package_path = "/home/you/packages"` in `typstgen.toml`.

To do it by hand instead, copy or symlink `templates/` into your Typst package directory:

```sh
# macOS
mkdir -p ~/Library/Application\ Support/typst/packages/local/business-templates
ln -s "$PWD/typst-business-templates/templates" \
  ~/Library/Application\ Support/typst/packages/local/business-templates/0.6.0

# Linux: ~/.local/share/typst/packages/local/business-templates/0.6.0
# Windows: %APPDATA%\typst\packages\local\business-templates\0.6.0
```

or point typstgen at any folder that contains `local/business-templates/0.6.0` with
`package_path` in your project's `typstgen.toml`:

```toml
package_path = "/path/to/packages"
```

The repository does the latter for its examples: `packages/local/business-templates/0.6.0` is a
link to `templates/`, and the example projects set `package_path = "../../packages"`.

Documents then import from the package:

```typst
#import "@local/business-templates:0.6.0": invoice
```

The package needs Typst 0.15 or later (`compiler = "0.15.0"` in `typst.toml`).

## Fonts

The running-text documents and the credentials sheet use the font preset from `company.json`
(Inter, Roboto, Source Sans 3 …, see [Branding](../../guides/branding/#font-presets)). The font
files are in the repository's
[`fonts/`](https://github.com/casoon/typst-business-templates/tree/main/fonts) folder. Copy the
families you use into your project and list the folder in `typstgen.toml`:

```toml
font_paths = ["fonts"]
```

The accounting documents and the `default` preset use Helvetica. Without it, Typst falls back to an
installed sans-serif font and prints a warning. Helvetica has no →, ✓, ☐/☑ or ⸻; these characters
come from Source Sans 3. Copy `fonts/Source Sans 3/` as well (the full font; subsets limited to
Latin lack these characters), otherwise Typst takes them from any font that has them, often a
serif one.

Continue with the [Quickstart](../quickstart/).

Use the `templates-v0.6.0` source release for reproducibility; historical
`v0.7.x` releases contain docgen. See [Versions](../../reference/releases/) and
[Migration](../../guides/migration/).
