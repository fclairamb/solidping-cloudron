#!/bin/bash

# Maps the Cloudron addons to SolidPing's environment variables, then starts
# the server as the cloudron user. Configuration reference:
# https://docs.solidping.io/configuration

set -eu

mkdir -p /app/data
chown -R cloudron:cloudron /app/data

# /app/data/env.sh holds the admin's own settings. It is sourced last, so it
# can also override what this script sets.
if [[ ! -f /app/data/env.sh ]]; then
    cat > /app/data/env.sh <<'ENVEOF'
# Extra SolidPing settings, sourced at each start (restart the app after a change).
# Reference: https://docs.solidping.io/configuration
# export SP_TELEGRAM_BOT_TOKEN=...
ENVEOF
    chown cloudron:cloudron /app/data/env.sh
fi

export SP_SERVER_LISTEN=":4000"
# The node registers under this name; the container's host name may change.
export SP_NODE_NAME=cloudron
export SP_BASE_URL="${CLOUDRON_APP_ORIGIN}"

# Everything SolidPing writes goes under /app/data, which Cloudron backs up:
# uploaded files (status page logos, screenshots) and the master key that
# encrypts the secrets stored in the database (created at the first start).
export SP_FILESTORAGE_LOCAL_ROOT=/app/data/files
export SP_ENCRYPTION_MASTER_KEY_FILE=/app/data/encryption.key
export SP_ENCRYPTION_GENERATE_KEY=true

# Plain key=value lines in the Cloudron log viewer, no colour codes.
export SP_LOG_FORMAT=text
export NO_COLOR=1

# Database: the postgresql addon. Its server is on the app's private network
# and speaks no TLS.
export SP_DB_TYPE=postgres
export SP_DB_URL="${CLOUDRON_POSTGRESQL_URL}?sslmode=disable"

# Outgoing email: the sendmail addon. SolidPing only sends credentials over
# TLS to a host other than localhost, so it uses the SMTPS port. The mail
# server's certificate is for the mail domain, not for the internal host name
# it is reached at, hence the skipped verification (internal network only).
if [[ -n "${CLOUDRON_MAIL_SMTP_SERVER:-}" ]]; then
    export SP_EMAIL_ENABLED=true
    export SP_EMAIL_HOST="${CLOUDRON_MAIL_SMTP_SERVER}"
    export SP_EMAIL_PORT="${CLOUDRON_MAIL_SMTPS_PORT}"
    export SP_EMAIL_PROTOCOL=tls
    export SP_EMAIL_INSECURESKIPVERIFY=true
    export SP_EMAIL_AUTHTYPE=plain
    export SP_EMAIL_USERNAME="${CLOUDRON_MAIL_SMTP_USERNAME}"
    export SP_EMAIL_PASSWORD="${CLOUDRON_MAIL_SMTP_PASSWORD}"
    export SP_EMAIL_FROM="${CLOUDRON_MAIL_FROM}"
    export SP_EMAIL_FROMNAME="${CLOUDRON_MAIL_FROM_DISPLAY_NAME:-SolidPing}"
fi

# Cloudron sign-in: the oidc addon, present only when the admin chose to let
# Cloudron users in (optionalSso). Password login stays on for the first admin.
if [[ -n "${CLOUDRON_OIDC_CLIENT_ID:-}" ]]; then
    export SP_OIDC_ENABLED=true
    export SP_OIDC_DISPLAY_NAME="${CLOUDRON_OIDC_PROVIDER_NAME:-Cloudron}"
    export SP_OIDC_ISSUER_URL="${CLOUDRON_OIDC_ISSUER}"
    export SP_OIDC_CLIENT_ID="${CLOUDRON_OIDC_CLIENT_ID}"
    export SP_OIDC_CLIENT_SECRET="${CLOUDRON_OIDC_CLIENT_SECRET}"
fi

# shellcheck source=/dev/null
source /app/data/env.sh

echo "==> Starting SolidPing"
cd /app/data
exec gosu cloudron:cloudron /app/code/solidping serve
