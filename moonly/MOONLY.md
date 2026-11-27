# Moonly's TablePro build

The `moonly` branch of this fork is upstream https://github.com/TableProApp/TablePro (base `fcb8da7c5`) plus
what Moonly.app needs to link the PostgreSQL, MySQL and Redis drivers and the SQL editor through SwiftPM.
Moonly uses it as the `macos/Vendor/TablePro` submodule.

License: AGPL-3.0-or-later (`LICENSE`). TablePro's trademark policy (`TRADEMARKS.md`) forbids the name
"TablePro" and its icon on modified builds: do not use either in the Moonly UI.

## Moonly changes

- `Package.swift` (root): our own. Its targets point at upstream's folders under `apple/`. It has no zstd and no tests, and links the static libraries from `apple/Libs`.
- `apple/Plugins/{PostgreSQL,MySQL,Redis}DriverPlugin/MoonlyEntry.swift`: public factories. The plugin classes are internal.
- `apple/Plugins/*DriverPlugin/MoonlyShared`: a symlink to `../Shared`, so each driver compiles the `Plugins/Shared` files the `DriverPlugin` template in `project.yml` compiles in. `Package.swift` excludes the three export-only ones.
- `apple/Plugins/*DriverPlugin/C*/shim.c`: empty, because SwiftPM needs one source file in a C target.
- `apple/Plugins/PostgreSQLDriverPlugin/CLibPQ/CLibPQ.h` and `apple/Plugins/MySQLDriverPlugin/CMariaDB/include/ma_tls.h`: one `#include` each, so no extra `-I` is needed.
- `apple/Packages/TableProGrammars/Sources/TreeSitterGrammars/moonly-stubs.c`: NULL parsers for the bash and JavaScript grammars, which `Package.swift` excludes.
- `apple/Packages/TableProGrammars/Sources/TableProGrammars/MoonlyBundle.swift`: replaces SwiftPM's resource accessor. Moonly's Makefile copies the `Queries`.
- `moonly/LinkCheck`: links everything into one binary. `swift run LinkCheck` (optionally `MOONLY_LINKCHECK_PG="host port user db"`).

## C libraries

`moonly/fetch-libs.sh` downloads release `libs-7` into `apple/Libs` (gitignored upstream) and keeps the universal `libpq`, `libpgcommon`, `libpgport` (PostgreSQL 17.4), `libmariadb` (Connector/C 3.4.4), `libhiredis` and `libhiredis_ssl`, `libssl` and `libcrypto` (OpenSSL 3.5), checked against `moonly/checksums.sha256` (those lines of `apple/Libs/checksums.sha256`). Moonly's `make menubar` runs it.

## Updating

Rebase `moonly` onto a newer upstream commit, run `swift run LinkCheck`, push, and bump the submodule in Moonly. If `apple/Libs/release` changed, update the tag in `fetch-libs.sh` and `moonly/checksums.sha256`.
