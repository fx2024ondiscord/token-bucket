# Security Policy

## Supported versions

Security fixes are made on the latest release and the `main` branch.

## Reporting a vulnerability

Please do not open a public issue for an exploitable vulnerability. Use GitHub's **Report a vulnerability** option in the repository's Security tab to send a private report. Include the affected version, impact, and a minimal reproduction. We will acknowledge reports as soon as practical and coordinate a fix before public disclosure.

This library is a local rate-limiting primitive, not a complete security system. Apply it on the server and independently validate request contents, authorization, and game state.
