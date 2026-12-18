# SolidPing for Cloudron

[Cloudron](https://www.cloudron.io/) app package of [SolidPing](https://www.solidping.io), open
source uptime monitoring with alerts, incidents and status pages. It runs the released SolidPing
binary, unchanged, on Cloudron's base image.

## Install

SolidPing is a Cloudron community app. In the Cloudron dashboard, open **App Store**, choose
**Community apps** (Cloudron 9.1 or later) and give this URL:

```
https://raw.githubusercontent.com/fclairamb/solidping-cloudron/main/CloudronVersions.json
```

Or with the [Cloudron CLI](https://docs.cloudron.io/packaging/cli/):

```bash
cloudron install --versions-url https://raw.githubusercontent.com/fclairamb/solidping-cloudron/main/CloudronVersions.json --location status
```

Cloudron picks up new versions of the package from the same URL.

The first login is `admin@solidping.io`, with a password printed once in the app's logs on the
`First login` line. SolidPing asks for a new password right away. The full guide:
https://docs.solidping.io/installation/cloudron.

## What the package does

| Cloudron | SolidPing |
|---|---|
| `postgresql` addon | the database (`SP_DB_TYPE=postgres`) |
| `localstorage` addon, `/app/data` | uploaded files, the master key that encrypts stored secrets, `env.sh` |
| `sendmail` addon | outgoing email (alerts, invitations, password resets) |
| `oidc` addon, optional | the **Cloudron** sign-in button, when the app is installed with Cloudron user management |
| `ping` capability | ICMP checks |
| app origin | `SP_BASE_URL` |

Other settings go in `/app/data/env.sh` (File manager or `cloudron exec`), sourced at each start,
or in `cloudron env set`. The [configuration reference](https://docs.solidping.io/configuration)
lists them.

## Develop

```bash
docker build -t solidping-cloudron:test .
test/smoke.sh solidping-cloudron:test
```

`test/smoke.sh` runs the image the way Cloudron does (read-only root file system, PostgreSQL on a
private network, the addons' variables, NET_RAW only), signs in as the first admin, runs an ICMP
check, restarts the app and signs in again. It needs Docker, `curl` and `jq`.

On a Cloudron of your own: `cloudron build` then `cloudron install` (or `cloudron update`).

## Releases

- `Dockerfile` pins the SolidPing image. Renovate bumps it; `bump.yml` then runs
  `scripts/bump.sh`, which sets `upstreamVersion`, bumps the package version (a SolidPing minor
  bumps the package minor, anything else the patch) and adds the `CHANGELOG` entry.
- On `main`, `release.yml` publishes a version that `CloudronVersions.json` does not list yet: it builds and smoke-tests the image,
  pushes `ghcr.io/fclairamb/solidping-cloudron:<version>`, adds it to `CloudronVersions.json`, tags
  `v<version>` and creates the GitHub release.
- A change to the package itself: bump `version` in `CloudronManifest.json` and add its `[x.y.z]`
  entry at the top of `CHANGELOG` in the same PR.

## Related

- [fclairamb/solidping](https://github.com/fclairamb/solidping): the server, its image and the
  docs.
- [Cloudron packaging docs](https://docs.cloudron.io/packaging/).
