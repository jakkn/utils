# utils

Small standalone glue scripts, one file per tool in `bin/`. Currently: `nwplay`
(launch Neverwinter Nights: Enhanced Edition clients, Linux only). See `README.md`
for usage.

## Layout

- `bin/<tool>`: the script. Bash, `set -euo pipefail`, an `# SPDX-License-Identifier:
  GPL-3.0-or-later` line, a `VERSION` variable and `-V/--version`.
- `completions/<tool>.bash` and `completions/_<tool>`: bash and zsh completion.
- `examples/<tool>.config`: example config, no secrets.
- `Makefile`: `make install [PREFIX=...]`, `make uninstall`, `make check`.
- `README.md`: one table row per tool, plus a section per tool.

## Checks

Run before every commit:

```bash
make check                     # shellcheck on bin/*, completions/*.bash and tests/run.sh
make test                      # tests/run.sh: fake client and fixtures, no game needed
zsh -n completions/_<tool>     # zsh completions are not covered by make check
```

All must pass. CI (`.github/workflows/ci.yml`) runs `make check` and `make test` on every
push to `main` and every pull request. Don't add `shellcheck disable` lines without a reason in a comment.

## Testing a tool

`tests/run.sh` builds a fake `nwmain-linux` and fixture profiles in a temp directory and
runs `nwplay` against them. Add a case there for every behaviour you add or fix, and check
exit codes as well as output: usage errors are 2, success is 0.

For a quick manual look, tools have a dry-run mode (`nwplay -n`) that prints what would run
and starts nothing. Point it at fixtures, not the real home directory:

```bash
XDG_DATA_HOME=$TMPDIR/fx NWPLAY_CONFIG=/nonexistent ./bin/nwplay -n --all
```

## Adding a tool

1. `bin/<tool>` with `--help` (examples first), `--version`, usage errors to stderr
   and exit code 2.
2. Completion files and an example config in the folders above.
3. A row and a section in `README.md`.
4. Keep passwords and other secrets out of scripts, examples and tests. Read them from
   the user's config, as `nwplay` does.

## Conventions

- Primary output on stdout, messages on stderr. Validate input before any side effect.
- Don't print or log passwords. Dry-run output masks them.
- Don't hardcode a user's paths, servers or profile names; use config with sensible
  defaults. The example config may name the maintainer's server (`bop.hackeriet.no`).
- Licence is GPL-3.0-or-later.

## Contributing

This is a GitHub project in the Bastion of Peace agent workspace. Follow `../CLAUDE.md`:
agents push branches and open pull requests with `bop-gh`, and never merge.

Git here is configured with `push.default=upstream`, so a plain
`git push` of a branch created from `origin/main` pushes to `main`. Create branches
with `--no-track` and always push with an explicit target:

```bash
git switch -c <name> --no-track origin/main
git push origin HEAD:refs/heads/<name>
bop-gh pr create --repo jakkn/utils --head <name> --title "..." --body-file <file>
```
