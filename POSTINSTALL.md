This app comes with a pre-setup admin account. It must change its password at the first login.

**Email**: `admin@solidping.io`<br/>
**Password**: printed once in the app's logs, on the line that starts with `First login`.
Lost it before signing in? Add `export SP_ADMIN_PASSWORD=...` to `/app/data/env.sh` and restart the app.

<sso>
Cloudron users can sign in with the **Cloudron** button. To give one access to an
organization, invite their email address from **Organization > Members**: the invitation is
accepted at their first Cloudron sign-in.
</sso>

Public status pages are served under `$CLOUDRON-APP-ORIGIN/s/`. SolidPing needs a domain
or subdomain of its own: it cannot run under a path.
