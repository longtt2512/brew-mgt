# App Surface Contract

BrewDock is a native macOS app, not a REST API or backend service. The public
surface for the MVP is the app UI plus the fixed Homebrew CLI boundary below.

## Dashboard

- Filter services by All, Running, Stopped, Error, and Favorites.
- Show service name, status, pid, user, plist/file path, and favorite toggle.
- Show selected-service details, latest command output, and action history.
- Show an explicit Diagnostics panel with a bounded log tail, failure hints,
  and Open/Reveal/Copy path actions.
- Provide toolbar actions for refresh, cleanup, and optional auto-refresh.

## Service Actions

For a selected service:

- Start
- Stop
- Stop Keep
- Restart
- Kill, with confirmation

After an action, BrewDock records action history in SwiftData and refreshes the
service list.

When dashboard sudo mode is enabled, service actions run through
`/usr/bin/sudo -n` with the same fixed argument arrays. Sudo actions require
confirmation and BrewDock never stores sudo passwords.

## Menu Bar Extra

- Show favorite services with current status.
- Provide quick Start, Stop, and Restart actions for each favorite.
- Provide Open BrewDock and Refresh actions.
- Provide Quit BrewDock action.

## Homebrew Boundary

Only these public CLI commands are in scope:

```text
brew services list --json
brew services info --all --json
brew services start <formula>
brew services stop <formula>
brew services stop --keep <formula>
brew services restart <formula>
brew services kill <formula>
brew services cleanup
/usr/bin/sudo -n <brew> services start|stop|restart|kill <formula>
```

Commands are executed through `Process.executableURL` and argument arrays. No
shell command strings, Homebrew Ruby internals, stored sudo passwords, or
backend server are allowed.

## Errors

The UI must show helpful messages for:

- Homebrew missing or executable not found.
- `brew services` command failure.
- JSON parse failure.
- No installed services.
- Permission denied or root-service action attempts.
- Sudo authorization required; instruct the user to run `sudo -v` in Terminal
  and retry.
- Missing, relative, directory, or unreadable service log paths requested from
  the Diagnostics panel.

Root-service message when sudo mode is off:

```text
Root-level Homebrew services need sudo. Enable Run with sudo for the action. BrewDock does not collect or store sudo passwords.
```
