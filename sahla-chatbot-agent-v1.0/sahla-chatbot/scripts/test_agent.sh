#!/usr/bin/env bash
# ============================================================
# Quick test of the deployed sahla-agent function (SSE output).
# ------------------------------------------------------------
# 1. Fill in the 3 variables below.
# 2. Get a USER_JWT: log into the app and print
#    Supabase.instance.client.auth.currentSession?.accessToken
#    (or create a test user + session with the anon key).
# 3. Run:  bash scripts/test_agent.sh "Où est ma commande ?"
# ============================================================
set -euo pipefail

SUPABASE_URL="https://YOUR-PROJECT-REF.supabase.co"
ANON_KEY="YOUR_ANON_KEY"
USER_JWT="A_LOGGED_IN_USER_ACCESS_TOKEN"

MESSAGE="${1:-Bonjour ! C'est quoi Sahla ?}"

curl -N -X POST "${SUPABASE_URL}/functions/v1/sahla-agent" \
  -H "Authorization: Bearer ${USER_JWT}" \
  -H "apikey: ${ANON_KEY}" \
  -H "Content-Type: application/json" \
  -d "{\"message\": \"${MESSAGE}\", \"language\": \"fr\"}"
echo
