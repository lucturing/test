module PushNotifications
  class Creator
    attr_accessor :user, :title, :body, :event, :deliver_at, :no_rollup, :meta

    def initialize(user:, title:, body:, event:, deliver_at: nil, no_rollup: false, meta: {})
      @user = user
      @title = title
      @body = body
      @event = event
      @deliver_at = deliver_at
      @no_rollup = no_rollup
      @meta = meta
    end

    def create
      return nil unless user.push_tokens.present?
      push_event = PushEvent.create(
        user: user,
        title: title,
        body: body,
        event: event,
        push_rollup: push_rollup,
        meta: meta
      )
      push_rollup.enqueue_for_delivery(deliver_at: deliver_at)
      push_event
    end

    def push_rollup
      return @push_rollup if @push_rollup
      return @push_rollup = PushRollup.create(user_id: user.id, event: event) if no_rollup

      @push_rollup = PushRollup.where(user_id: user.id, event: event).undelivered.first
      @push_rollup = PushRollup.create(user_id: user.id, event: event) if @push_rollup.nil?
      @push_rollup
    end
  end
end
