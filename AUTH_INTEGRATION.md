# Azure authentication integration

Work is on `integration/azure-auth`, based on the team's `Backend-Test` branch.
The team's role-specific screens are retained. No changes have been pushed.

## Connected flows

- `POST /api/auth/register` sends `name`, `email`, `password`, `role`, and `agreed`.
  The verification response stays on the signup screen; it never creates a session.
- `POST /api/auth/login` reads `accessToken`, `tokenType`, `expiresAt`, and nested `user`.
  The returned role selects the matching Reader, Student, Educator, Publisher, or Admin tabs.
- `POST /api/auth/resend-verification` resends to the pending verification address.
- `GET /api/me` rechecks a session when the app becomes active. A 401/403 clears it.
- Logout clears the local session. There is no call to a nonexistent logout endpoint.
- Tokens live in memory and expire within 30 minutes or at the server expiry, whichever
  comes first. Closing the app requires another login. Passwords/tokens are not persisted.
- Unknown roles and expired login responses are rejected. A delayed login response cannot
  undo a logout.

The Azure origin is configured in `Services/AuthStore.swift`. Tests inject a URLSession
whose URLProtocol handles every request locally, so they do not access Azure or send email.

## Validation

Run `sh Tests/run_auth_checks.sh` on macOS with Xcode command-line tools.
It compiles the actual User model and AuthStore and checks registration, verification,
login decoding/errors, role handling, session refresh, expiry rejection, and logout races.

All 16 auth checks passed. All app Swift sources also passed direct typechecking against
the iOS Simulator SDK, including the SwiftUI preview macros.

The Xcode simulator build currently requires installing the missing iOS 26.2 platform
from Xcode Settings > Components. Tests do not replace an end-to-end simulator test.

## Still pending

- Backend enforcement of the agreed Sheridan-only account policy.
- Educator signup and administrator approval. Until those backend changes are deployed,
  signup offers Reader and Student only, matching the currently deployed API.
- Admin and publisher feature endpoints still target the team's local backend; this change
  connects authentication only. Those APIs need separate integration before those features work.
- Password recovery and persistent sign-in are not implemented.

Manual acceptance after the platform is installed: register with an inbox you control,
confirm signup leaves you signed out, verify via email, sign in, confirm the correct role
screen, resend on an unverified account, and log out. Do not commit test passwords or tokens.
