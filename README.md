# utils

Small glue scripts. Each tool is a single file in `bin/`.

| Tool | What it does |
|---|---|
| [`nwplay`](#nwplay) | Launch one or more Neverwinter Nights: Enhanced Edition clients (player or DM) against a server (Linux) |

## Install

```bash
make install                      # to ~/.local (bin, bash and zsh completions)
make install PREFIX=/usr/local
make uninstall
```

Make sure `~/.local/bin` is on your `PATH`.

## nwplay

Starts several NWN:EE clients at once, each with its own user directory
("profile"), connected to a server from your config. One of them can be a DM.

```bash
nwplay                              # player, default server, default profile
nwplay -s staging -u 1,2            # profiles 1 and 2 on staging
nwplay -s prod --all --dm-user 2    # profile 2 as DM, all others as players
nwplay -n -s prod --all             # dry run: print commands, launch nothing
nwplay --list                       # servers, profiles, aliases
```

### Setup

1. `mkdir -p ~/.config/nwplay && cp examples/nwplay.config ~/.config/nwplay/config`
2. `chmod 600 ~/.config/nwplay/config`
3. Edit it: servers, passwords, optional aliases.
4. `nwplay --list` to check what it found.

### Profiles

A profile is an NWN user directory. Unless the config defines `PROFILE_DIR`,
they are discovered as `~/.local/share/*/nwn.ini`. Directories that look like
backups (`.bak`, `.old`, `backup`, ...) are skipped. `Neverwinter Nights` is
called `default`; every other profile uses its directory name.

Aliases give short names, so `ALIAS[2]=nwn-gog` lets you type `-u 2`.

### Passwords

Per server, plain text or `cmd:<command>`, run at launch:

```bash
SERVER_PLAYER_PASS[prod]="cmd:pass show nwn/prod"
```

Caveats:
- The config is sourced as bash, so it can run code. Keep it `chmod 600` and
  in your own home directory.
- `nwmain` takes the password as a command-line argument, so it is visible in
  `ps` while a client runs. Dry runs mask it.

### Troubleshooting

- `Failed to set up alias: HD0 ... database is locked`: two clients share one
  directory. `nwplay` now refuses to launch such a pair and names both
  profiles. Fix the profile's `nwn.ini` (`HD0` and the other aliases must point
  at its own directory), launch only one of them, or pass `--force`.
  A single profile with a wrong `HD0` still launches, with a warning.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
