# ActionWebhook v1.0.0 Release Notes

First stable release of ActionWebhook — a Rails-friendly framework for delivering structured webhooks, modelled on ActionMailer.

## Highlights

### ActionMailer-inspired API

Familiar `deliver_now` and `deliver_later` methods with a clean, Rails-idiomatic design. If you know ActionMailer, the patterns will feel immediately familiar.

### ERB template system

Dynamic JSON payload generation using embedded Ruby templates. Templates follow Rails conventions and support complex data structures and conditional logic.

### Reliable delivery

Built-in retry logic with exponential backoff, configurable per webhook class. Supports broadcasting to multiple endpoints in a single call, with independent headers per endpoint.

### ActiveJob integration

Background delivery via `ActionWebhook::DeliveryJob`, using your application's existing queue infrastructure. Supports custom queues and delayed delivery.

### Lifecycle callbacks

`after_deliver` and `after_retries_exhausted` hooks for monitoring, alerting, and audit logging.

### Test support

Set `delivery_method = :test` to capture deliveries in `ActionWebhook::Base.deliveries` without making HTTP requests.

## Quick Start

```ruby
# app/webhooks/user_webhook.rb
class UserWebhook < ActionWebhook::Base
  def user_created
    @user = params[:user]
    deliver([{ url: 'https://api.example.com/webhooks' }])
  end
end
```

```erb
<%# app/webhooks/user_webhook/user_created.json.erb %>
{
  "event": "user.created",
  "user": { "id": <%= @user.id %>, "email": "<%= @user.email %>" }
}
```

```ruby
UserWebhook.user_created(user: @user).deliver_later
```

## Requirements

- Ruby >= 3.1.0
- Rails >= 7.0

## Resources

- [Documentation](./docs)
- [GitHub](https://github.com/vinayuttam/action_webhook)
- [Changelog](./CHANGELOG.md)
