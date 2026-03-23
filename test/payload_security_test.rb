# frozen_string_literal: true

require "test_helper"
require "json"
require "openssl"
require "tmpdir"
require "fileutils"

class PayloadSecurityTest < ActiveSupport::TestCase
  # ---------------------------------------------------------------------------
  # Helpers
  # ---------------------------------------------------------------------------

  # Write a temporary ERB template and return its directory + file path.
  def with_template(content)
    dir = Dir.mktmpdir
    path = File.join(dir, "test.json.erb")
    File.write(path, content)
    yield path
  ensure
    FileUtils.remove_entry(dir)
  end

  # ---------------------------------------------------------------------------
  # Fix 1: TemplateContext — instance variable access & json_escape helper
  # ---------------------------------------------------------------------------

  test "TemplateContext exposes assigns as instance variables" do
    ctx = ActionWebhook::Base::TemplateContext.new(name: "Alice", age: 30)
    assert_equal "Alice", ctx.instance_variable_get(:@name)
    assert_equal 30,      ctx.instance_variable_get(:@age)
  end

  test "json_escape produces valid JSON for a plain string" do
    ctx = ActionWebhook::Base::TemplateContext.new({})
    assert_equal '"hello"', ctx.json_escape("hello")
  end

  test "json_escape escapes double quotes in strings" do
    ctx = ActionWebhook::Base::TemplateContext.new({})
    assert_equal '"say \"hi\""', ctx.json_escape('say "hi"')
  end

  test "json_escape escapes backslashes in strings" do
    ctx = ActionWebhook::Base::TemplateContext.new({})
    assert_equal '"C:\\\\path"', ctx.json_escape('C:\path')
  end

  test "json_escape handles nil as JSON null" do
    ctx = ActionWebhook::Base::TemplateContext.new({})
    assert_equal "null", ctx.json_escape(nil)
  end

  test "json_escape handles integers without quotes" do
    ctx = ActionWebhook::Base::TemplateContext.new({})
    assert_equal "42", ctx.json_escape(42)
  end

  test "json_escape handles booleans without quotes" do
    ctx = ActionWebhook::Base::TemplateContext.new({})
    assert_equal "true",  ctx.json_escape(true)
    assert_equal "false", ctx.json_escape(false)
  end

  test "render_json_template makes @variable available in ERB" do
    webhook = ActionWebhook::Base.new

    with_template('{ "name": "<%= @name %>" }') do |path|
      result = webhook.send(:render_json_template, path, { name: "Alice" })
      assert_equal({ "name" => "Alice" }, result)
    end
  end

  test "render_json_template json_escape helper prevents JSON injection" do
    webhook = ActionWebhook::Base.new
    dangerous = 'O\'Brien "the great"'

    with_template('{ "name": <%= json_escape(@name) %> }') do |path|
      result = webhook.send(:render_json_template, path, { name: dangerous })
      assert_equal({ "name" => dangerous }, result)
    end
  end

  test "render_json_template raises ArgumentError on invalid JSON output" do
    webhook = ActionWebhook::Base.new

    with_template("not json at all") do |path|
      assert_raises(::JSON::ParserError) do
        webhook.send(:render_json_template, path, {})
      end
    end
  end

  # ---------------------------------------------------------------------------
  # Fix 2: HMAC payload signing
  # ---------------------------------------------------------------------------

  test "sign_payload returns headers unchanged when no secret is configured" do
    webhook = ActionWebhook::Base.new
    headers = { "Content-Type" => "application/json" }

    result = webhook.send(:sign_payload, headers, '{"event":"test"}', {})
    assert_equal headers, result
  end

  test "sign_payload adds signature header using class-level signing_secret" do
    klass = Class.new(ActionWebhook::Base) { self.signing_secret = "my_secret" }
    webhook = klass.new
    payload_json = '{"event":"test"}'

    result = webhook.send(:sign_payload, { "Content-Type" => "application/json" }, payload_json, {})

    expected_sig = "sha256=#{OpenSSL::HMAC.hexdigest('SHA256', 'my_secret', payload_json)}"
    assert_equal expected_sig, result["X-Webhook-Signature"]
  end

  test "sign_payload uses per-endpoint signing_secret over class-level secret" do
    klass = Class.new(ActionWebhook::Base) { self.signing_secret = "class_secret" }
    webhook = klass.new
    payload_json = '{"event":"test"}'
    detail = { signing_secret: "endpoint_secret" }

    result = webhook.send(:sign_payload, {}, payload_json, detail)

    expected_sig = "sha256=#{OpenSSL::HMAC.hexdigest('SHA256', 'endpoint_secret', payload_json)}"
    assert_equal expected_sig, result["X-Webhook-Signature"]
  end

  test "sign_payload uses configurable signature_header name" do
    klass = Class.new(ActionWebhook::Base) do
      self.signing_secret = "secret"
      self.signature_header = "X-Hub-Signature-256"
    end
    webhook = klass.new
    payload_json = '{"event":"test"}'

    result = webhook.send(:sign_payload, {}, payload_json, {})

    assert result.key?("X-Hub-Signature-256"), "Expected custom header to be present"
    refute result.key?("X-Webhook-Signature"), "Default header should not be present"
  end

  test "signature_header defaults to X-Webhook-Signature" do
    assert_equal "X-Webhook-Signature", ActionWebhook::Base.signature_header
  end

  test "signing_secret defaults to nil" do
    assert_nil ActionWebhook::Base.signing_secret
  end

  test "HMAC signature is sha256= prefixed hexdigest" do
    klass = Class.new(ActionWebhook::Base) { self.signing_secret = "s3cr3t" }
    webhook = klass.new
    payload_json = '{"id":1}'

    result = webhook.send(:sign_payload, {}, payload_json, {})
    sig = result["X-Webhook-Signature"]

    assert sig.start_with?("sha256="), "Signature must start with 'sha256='"
    hex = sig.sub("sha256=", "")
    assert_match(/\A[0-9a-f]{64}\z/, hex, "Should be a 64-char hex string")
  end
end
