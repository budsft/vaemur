# Security policy

## Supported versions

Fixes go into the latest release. Please update before reporting.

## Reporting a vulnerability

Please report security issues privately, not in a public issue: use
**[Report a vulnerability](https://github.com/budsft/vaemur/security/advisories/new)**
on the repository's Security tab.

Include what you found, how to reproduce it, and the Vaemur version
(`vaemur --version`) and distribution. You should hear back within a week.
Once a fix is released, the advisory is published with credit to you,
unless you'd rather stay anonymous.

Vaemur runs as your user and talks only to the session D-Bus (notifications,
the tray, KWin) and its own config directory, so the most likely issues are
in how it handles its state file or D-Bus messages. Reports about those are
especially welcome.
