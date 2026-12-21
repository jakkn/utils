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

### Servers

`-s` takes a server name from the config, or any address as `host[:port]`:

```bash
nwplay -s staging -u 1
nwplay -s bop-test.hackeriet.no:5122 -u 1    # not in the config, or on another port
```

A configured name always wins. Otherwise the value is used as an address if it
contains a dot or a colon (so a mistyped name like `stagng` is reported as an
unknown server) and the port, if given, is 1-65535.

An address has no passwords of its own. If a configured server has the same host
(case-insensitive, port ignored; an exact `host:port` match is preferred),
`nwplay` uses that server's passwords and says so on stderr. Otherwise it
connects without a password, or with `NWPLAY_PASSWORD` (see below).

### Foreground mode (`--wait`)

By default `nwplay` starts the clients in the background and returns at once.
With `--wait` it stays in the foreground and exits with the client's exit code:

- One client: `nwplay` `exec`s `nwmain-linux`, so the client takes its place and
  is the caller's direct child, and gets its signals.
- Several clients: `nwplay` waits for all of them, passes on `SIGTERM`, `SIGINT`
  and `SIGHUP`, and exits with the first non-zero exit code.
- stdin, stdout and stderr are passed through. `nwplay` itself writes one
  "Launching ..." line to stderr per client and nothing to stdout.

This makes it usable as the command under a wrapper that needs a foreground
process, for example a headless compositor:

```bash
gamescope --backend headless -W 1024 -H 768 -w 1024 -h 768 -- nwplay --wait -s local -u 2
```

`-n/--dry-run` still only prints the commands, with the password masked.

### Overriding the password for one run

`NWPLAY_PASSWORD` (player clients) and `NWPLAY_DM_PASSWORD` (the DM client)
override the configured password for that run only. They are plain text, win
over the config (even when set to an empty string), and are removed from the
environment before the client starts.

```bash
NWPLAY_PASSWORD=temporary nwplay --wait -s local -u 2
```

This matters when a server sets a temporary password while it boots: a client
that offers any other password in that window is refused and does not retry.
Pass the temporary one for that run, or start the client after the window.

### Troubleshooting

- `Failed to set up alias: HD0 ... database is locked`: two clients share one
  directory. `nwplay` now refuses to launch such a pair and names both
  profiles. Fix the profile's `nwn.ini` (`HD0` and the other aliases must point
  at its own directory), launch only one of them, or pass `--force`.
  A single profile with a wrong `HD0` still launches, with a warning.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
