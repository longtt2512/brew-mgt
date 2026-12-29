# Reference: Homebrew JSON output shapes

Source: Homebrew CLI (`brew help`, `man brew`). Captured 2026-06-15. Verify
against the installed `brew` version on the target machine before relying on
exact fields — Homebrew evolves.

The Homebrew client parses these structured outputs rather than
scraping human-readable text.

## `brew services list --json`

Observed/supported shape:

```jsonc
[
  {
    "name": "postgresql@16",
    "status": "started",
    "user": "long",
    "file": "/Users/long/Library/LaunchAgents/homebrew.mxcl.postgresql@16.plist",
    "pid": 12345,
    "exit_code": 0,
    "error": null
  }
]
```

`status` values seen or expected: `started`, `stopped`, `error`,
`none`/`unknown`. Unknown values must be preserved as `unknown(rawValue)`.

## `brew services info --all --json`

Homebrew versions may vary. BrewDock accepts either a top-level array or an
object containing a `services` array and treats all fields as optional except
the service name.

```jsonc
[
  {
    "name": "redis",
    "service_name": "homebrew.mxcl.redis",
    "running": true,
    "loaded": true,
    "pid": 12345,
    "user": "long",
    "file": "/Users/long/Library/LaunchAgents/homebrew.mxcl.redis.plist",
    "command": "redis-server /opt/homebrew/etc/redis.conf",
    "working_dir": "/opt/homebrew",
    "log_path": "/opt/homebrew/var/log/redis.log",
    "error_log_path": "/opt/homebrew/var/log/redis.err.log"
  }
]
```

## Legacy inventory references

The older Spring Boot inventory direction used these package JSON shapes. They
are retained only as historical reference for future package-inventory work.

### `brew info --json=v2 [name]`

Top level has two arrays: `formulae` and `casks` (different shapes).

```jsonc
{
  "formulae": [
    {
      "name": "git",
      "versions": { "stable": "2.45.0" },
      "installed": [ { "version": "2.45.0" } ],
      "outdated": false,
      "pinned": false,
      "desc": "Distributed revision control system",
      "homepage": "https://git-scm.com",
      "dependencies": ["gettext", "pcre2"]
    }
  ],
  "casks": [
    {
      "token": "visual-studio-code",
      "version": "1.90.0",
      "installed": "1.89.0",
      "outdated": true,
      "name": ["Visual Studio Code"],
      "desc": "Code editor",
      "homepage": "https://code.visualstudio.com/"
    }
  ]
}
```

Key normalization notes for `Package`:

- Formula identity is `name`; cask identity is `token`. Normalize both to
  `name`.
- Formula installed version: `installed[].version`; cask installed version:
  `installed` (string).
- `outdated` and `pinned` are present on formulae; casks expose `outdated`.

### `brew outdated --json=v2`

```jsonc
{
  "formulae": [
    { "name": "node", "installed_versions": ["20.10.0"], "current_version": "22.3.0", "pinned": false }
  ],
  "casks": [
    { "name": "visual-studio-code", "installed_versions": ["1.89.0"], "current_version": "1.90.0" }
  ]
}
```

## Friction

Homebrew JSON shape can vary between versions. BrewDock's parser must treat
optional fields defensively and avoid crashing on additional or missing fields.
