# Changelog

## [Unreleased]

## [1.1.0] - 2026-12-30

### Changed

- `spamtroll_send_author_ip` now defaults to true, so scans send the author's IP
  address to the Spamtroll API. Forums that never saved this setting will start
  sending author IP after upgrading — check your privacy notice or set
  `spamtroll_send_author_ip` to false to opt out; already saved values, including
  `false`, are kept. Only the current request IP from the post request is sent;
  requests without one (for example email replies or MCP) and API, import,
  system and impersonated requests omit the IP. Blank values are never sent.
  README and the setting description explain what is sent and how to disable it.

### Security

- Content over the API's 64 KiB limit is now queued for human review instead of
  being published unscanned, so padding a post past the limit can no longer
  bypass moderation.

### Fixed

- A scan skipped because the API answered with an HTTP error now leaves a log line with
  the status code only (never the key, content or response body). HTTP 402 logs
  `Spamtroll scan skipped: scan quota exhausted`, so content published unscanned
  after the quota is spent is no longer silent. Fail-open behavior is unchanged.
- Unexpected errors inside the post gate (database or guardian outages) fall
  through to native posting/moderation instead of breaking post creation.
- The User-Agent is derived from a single `Client::VERSION` constant, pinned to
  the `plugin.rb` version header by `spec/lib/version_spec.rb`. The test harness
  is safe to rerun.

## [1.0.2] - 2026-12-01

- Refer to the [Spamtroll limits and quotas FAQ](https://spamtroll.io/faq#limits) for current scan allowances and reset times.

## 1.0.1 — 2026-10-04

- Accept finite signed raw API scores; the backend uses an open-ended additive
  scale, so negative safe results and blocked scores over 100 are valid.
- Preserve strict status/envelope validation and reject nonnumeric/nonfinite scores.
- Add client and real moderation regressions; high-score blocked posts enter review.

## 1.0.0 — 2026-10-04

- Public new topic/reply checks using the canonical platform-key scan API.
- Human moderation through the native Discourse queue for blocked verdicts;
  optional review of suspicious verdicts and preservation of native approval rules.
- Disabled by default, server-only secret key, private/staff/trusted/import exclusions
  and optional author metadata disabled by default.
- Bounded TLS requests, strict verdict validation and API failure fallback.
- Real-core moderation/approval/privacy tests and release/main CI configuration.

Publication and completed verification evidence belong in PUBLICATION.md.
