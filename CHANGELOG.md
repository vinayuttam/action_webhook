# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- HMAC-SHA256 payload signing via `signing_secret` and `signature_header` class attributes. Secrets can be set globally on the webhook class or per-endpoint via `signing_secret:` in the endpoint hash. The signature is emitted as `sha256=<hexdigest>` in the configured header (default: `X-Webhook-Signature`).
- `TemplateContext` — ERB templates now evaluate in a dedicated context object that exposes webhook variables as instance variables (`@user`, `@order`, etc.) and provides a `json_escape` helper method. `json_escape(value)` produces a safe JSON literal for any Ruby value, preventing JSON injection from untrusted string data.
- `trim_mode: "-"` on `ERB.new` so `-%>` can be used to suppress trailing newlines from loop lines.

### Changed

- `render_json_template` now uses `ERB#result` with a `TemplateContext` binding instead of `ERB#result_with_hash`. Template variables are now available as `@variable` (instance variables) rather than bare local variables, consistent with the documented examples.
- `post_webhook` serialises the payload to JSON once and passes the string to each endpoint, avoiding repeated serialisation and ensuring the HMAC signature covers the exact bytes sent over the wire.

## [1.3.2] - 2026-03-23

### Security

- Updated httparty dependency to `>= 0.24.0` to address a reported vulnerability.

## [1.3.1] - 2025-10-25

### Security

- Updated httparty dependency from `~> 0.18.1` to `~> 0.21.0` to address a Dependabot security alert.

## [1.3.0] - 2025-09-22

### Added

- Rails 8.x compatibility.

### Changed

- ActiveJob dependency constraint widened to `">= 7.0", "< 9.0"` to support Rails 7.x and 8.x.

## [1.2.1] - 2025-07-31

### Added

- `debug_headers` class attribute. When enabled, each request logs the default headers, processed headers, final headers, target URL, and payload size via `Rails.logger`.

## [1.2.0] - 2025-07-30

### Added

- Array-based header format. Headers can now be provided as `[{ 'key' => 'Name', 'value' => 'Value' }]` in addition to the existing hash format, making it straightforward to store and retrieve headers from a database.
- Support for both string keys (`'key'`/`'value'`) and symbol keys (`:key`/`:value`) in the array format.
- Graceful handling of malformed header items — invalid entries are skipped with a warning log rather than raising.

## [1.1.0] - 2025-06-06

### Changed

- Retry logic now targets only the endpoints that failed. Successful endpoints in a batch are not retried on subsequent attempts.
- `after_deliver` callback is invoked immediately for the successful subset of a delivery, rather than waiting for all retries to settle.

## [1.0.0] - 2025-06-06

First stable release.

### Added

- `ActionWebhook::Base` — core base class with `deliver_now` and `deliver_later`, modelled on ActionMailer.
- ERB template system. Templates live at `app/webhooks/<class_name>/<event_name>.json.erb` and have access to all instance variables set in the webhook method.
- Configurable retry logic with exponential, linear, and fixed backoff strategies, plus jitter.
- ActiveJob integration via `ActionWebhook::DeliveryJob` for background delivery.
- `after_deliver` and `after_retries_exhausted` lifecycle callbacks.
- Fan-out delivery — a single call can target multiple endpoint URLs with independent headers.
- Test mode — set `delivery_method = :test` to capture deliveries in `ActionWebhook::Base.deliveries` without making HTTP requests.
- Per-class configuration for `max_retries`, `retry_delay`, `retry_backoff`, `retry_jitter`, `default_headers`, and `deliver_later_queue_name`.

## [0.1.1] - 2025-05-27

### Fixed

- Ensured the event name is always extracted correctly from caller locations when the method path contains a `#` separator.

## [0.1.0] - 2025-04-25

### Added

- Initial working release with basic webhook delivery functionality.
