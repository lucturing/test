# Subscribe to any Notifications::Events here

Notifications::Event.subscribe(
  Notifications::Event::COMMENT_CREATED
) do |payload|
  # Note: this does not push out an update to a single conversation, but to all user conversations.
  WasabiSchema.subscriptions.trigger(
    'conversations',
    {},
    nil,
    scope: payload[:user_id]
  )
end
