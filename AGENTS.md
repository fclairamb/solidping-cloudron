# AGENTS.md

Agent instructions for every coding agent. `CLAUDE.md` is a one-line `@AGENTS.md` stub: edit this file.

Cloudron app package of SolidPing (`../solidping`). How it works and how it is released: `README.md`.
User guide: `web/docs/docs/installation/cloudron.md` in `../solidping`.

## Rules

- The package runs the released SolidPing binary, copied from `ghcr.io/fclairamb/solidping:<version>`.
  Never patch or rebuild SolidPing here: a missing behaviour is a change in `../solidping`.
- `start.sh` only maps Cloudron's addons and paths to `SP_*` variables. Everything written goes under
  `/app/data`; `/app/code` is read-only at run time.
- No default password: SolidPing generates the first admin's password and logs it once.
- The package version is its own semver, not SolidPing's (`upstreamVersion`). Every version has a
  `[x.y.z]` entry at the top of `CHANGELOG` (Cloudron's format, not Keep a Changelog).
  `CloudronVersions.json` is written by `release.yml` only, never by hand.
- Before a push: `shellcheck start.sh scripts/*.sh test/*.sh`, then `docker build -t solidping-cloudron:test .`
  and `test/smoke.sh solidping-cloudron:test`.
- Never name a real company: use `acme`. PR titles are conventional commits.
