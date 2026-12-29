# Spamtroll for Discourse

Scan eligible new public topics/replies with [Spamtroll](https://spamtroll.io).
Blocked verdicts enter Discourse's existing moderator approval queue. A moderator
can approve or reject them. Valid safe verdicts continue normally; suspicious
verdicts enter the queue only when configured. API failures continue through
native Discourse posting/moderation without inventing a safe verdict.

Version 1.0.1 is verified by 48 passing real-core tests on both Discourse v2026.9.0
and main commit 67bc74d0. The public [source repository](https://github.com/spamtroll/spamtroll-discourse)
is available. Release/Meta publication evidence is recorded in `PUBLICATION.md`;
do not assume a Meta announcement has been sent.

## Scan limits

See [Limits and quotas](https://spamtroll.io/faq#limits) for current scan allowances, reset times and
request limits.

## Compatibility and installation

Targets Discourse v2026.9.0 and later compatible releases. CI also tests current
main; compatibility is evidence for the tested commits, not a guarantee for every
future release. A hosting environment that allows third-party server plugins is
required, together with a Spamtroll account/platform API key.

Create a Discourse integration in the [Spamtroll setup wizard](https://spamtroll.io/dashboard/setup) and copy its platform API key.

For a standard Docker deployment, append the Git command to the existing
`hooks.after_code` plugin commands in `containers/app.yml`. Preserve the other
plugins, follow their existing command prefix and use your container name.

```yaml
hooks:
  after_code:
    - exec:
        cd: $home/plugins
        cmd:
          - git clone https://github.com/spamtroll/spamtroll-discourse.git
```

From `/var/discourse`, run `sudo ./launcher rebuild app` to apply the change.
See the [official Discourse installation guide](https://meta.discourse.org/t/install-a-plugin/19157)
for other layouts.

In administrator site settings, enter `spamtroll_api_key` and enable
`spamtroll_enabled`. The plugin defaults to disabled. Settings are server-only,
and the key is marked secret. Scans send the author's IP address to the Spamtroll
API by default; set `spamtroll_send_author_ip` to false to disable it (see below).
Scan requests use the fixed HTTPS Spamtroll endpoint
and the `X-API-Key` header; redirects are not followed.

| Setting | Default | Behavior |
| --- | --- | --- |
| `spamtroll_max_trust_level` | 1 | Scan users at trust levels 0–1; staff always skipped. |
| `spamtroll_review_suspicious` | false | Also queue suspicious verdicts when enabled. |
| `spamtroll_send_author_email` | false | Include the author's email when enabled. |
| `spamtroll_send_author_ip` | true | Send the current request IP to the Spamtroll API. Requests without one (email replies, MCP, other internal paths) and API, import, system and impersonated requests omit the IP. Set to false to stop sending author IP. |

Forums that never saved `spamtroll_send_author_ip` will start sending the author's
IP address to the Spamtroll API after upgrading; check your privacy notice or
disable the setting. Upgrades keep any already saved setting value, including a
saved `false`.

Staff/trusted users, private messages, restricted categories, imported/reviewed
posts and explicit validation bypasses are skipped. Native approval policies keep
their existing reasons. The plugin does not scan edits, registrations or historical
posts, and does not delete posts, ban or silence users based on Spamtroll verdicts.

## Verify the first scan

Post a benign new topic or reply in an unrestricted category using a
non-staff account at trust level 0 or 1. Confirm the first scan in the
Spamtroll dashboard. When review is enabled, inspect held items in Discourse’s
native review queue.

## Data and failure behavior

The default request sends public title/body content, source `comment` and the
author's IP address to the hosted service. Only the current request IP from the
post request is sent; requests without one (for example email replies, MCP or
other internal paths) and API, import, system and impersonated requests omit the
field, and blank values are never sent. Author email is optional and disabled
by default. Forums that never saved `spamtroll_send_author_ip` will start
sending author IP after upgrading — check your privacy notice or disable the
setting (existing installations keep any saved value, including `false`).
Consider these fields when updating the forum's privacy notice. The API sees
the forum server's connection IP even when author IP is omitted. Private
messages and restricted-category content are never submitted by this plugin.

Requests have a five-second total deadline, smaller connection/read/write limits,
no automatic retries and TLS certificate verification. Content over the API's
64 KiB limit is queued for human review instead of being published; it is not partially classified. Responses are bounded to
64 KiB and require the canonical successful envelope, known status and a finite numeric raw score. Raw scores are signed and additive;
negative values and scores over 100 are valid. Moderation follows the API status,
not a client-side percentage interpretation. Invalid responses, transport/TLS errors, timeout, authentication,
quota and rate-limit errors all return to native posting/moderation.

No API key, content, author identity, response body or remote error text is written
to plugin logs. Transport/parser errors log only the exception class, and an HTTP error
logs only its status code: when the scan quota is exhausted (HTTP 402) the log gets
`Spamtroll scan skipped: scan quota exhausted (HTTP 402); content is published unscanned`
for each affected post, so a spent quota is visible in `production.log`. Queued content
uses Discourse's normal reviewable storage; the plugin stores no extra verdict text
or credentials there. Availability/accuracy/service pricing are not guaranteed by
the plugin's MIT license.

## Verification and package

`spec/lib/client_spec.rb` checks transport, bounds, strict envelopes and secret
handling. `spec/integration/post_gate_spec.rb` runs real Discourse creation,
moderation and approval with offline HTTP stubs; it never calls the live scan API.
CI uses Discourse's official test image with PostgreSQL/Redis and a release/main
matrix. `scripts/test_core.sh CORE_PATH PLUGIN_PATH` runs inside a disposable test
container/CI environment and must not be run against a production database.

After committing a verified candidate, `bash scripts/build.sh` archives the committed
runtime, settings, documentation and MIT notice into `dist/` with a SHA256 manifest.
Generated dependency checkouts, caches, tests and local credentials are excluded.

Report issues in the public repository. See `PUBLICATION.md` for release evidence,
the reviewable announcement and actual publication outcome.
