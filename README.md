# Safty Consent Banner — Google Tag Manager template

A tag template for Google Tag Manager that

1. sets **Google Consent Mode v2 to `denied`** for every signal (except `security_storage`)
   the moment it fires, with `wait_for_update` (default 500 ms) and an optional region list;
2. loads the Safty cookie banner for your site from `https://cdn.safty.eu/c/<site key>.js`;
3. passes the visitor's answer to Google with `updateConsentState` — on a returning visit at once,
   and every time the visitor answers or withdraws.

Which Google signal follows which banner category is decided by the banner itself
(`SaftyConsent.googleConsent()`), so the template and the banner can never disagree.

## Setup

1. Templates → Tag Templates → New → ⋮ → Import → `template.tpl` → Save.
2. Tags → New → **Safty Consent Banner** → enter your site key (app.safty.eu → Install).
3. Trigger: **Consent Initialization – All Pages**. Publish.

## The limit you should know about

GTM loads after anything written directly in `<head>`. A banner started from GTM therefore cannot
hold back what the page fetches before it: Google tags in the container still start in the denied
state, but their scripts are downloaded, and tags pasted outside GTM go out before the banner.

**Best setup:** also paste `<script src="https://cdn.safty.eu/c/<site key>.js"></script>` as the
first element of `<head>`. It holds trackers back from the first byte; the template then finds the
banner running, loads nothing, and only connects the answers to Consent Mode.

## Permissions

| Permission | Why |
|---|---|
| Accesses consent state (write, 7 types) | default and update of the Consent Mode signals |
| Writes to the data layer: `ads_data_redaction`, `url_passthrough` | the two checkboxes |
| Injects scripts: `https://cdn.safty.eu/c/*` | the banner |
| Accesses globals: `SaftyConsent` (read), `.getState`, `.googleConsent`, `.on` (execute) | reads the answer, listens for changes |
| Logs to console (debug only) | a message when the banner fails to load |

## License

Copyright 2026 Websitters sp. z o.o.

Apache 2.0, see `LICENSE`.
