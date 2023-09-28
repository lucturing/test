module PushNotifications
  class Creator
    attr_accessor :user,
                  :title,
                  :body,
                  :event,
                  :deliver_at,
                  :no_rollup,
                  :meta,
                  :priority,
                  :deliver_now

    def initialize(
      user:,
      title:,
      body:,
      event:,
      deliver_at: nil,
      no_rollup: false,
      meta: {},
      priority: 'default',
      deliver_now: false
    )
      @user = user
      @title = title
      @body = body
      @event = event
      @deliver_at = deliver_at
      @no_rollup = no_rollup
      @meta = meta
      @priority = priority
      @deliver_now = deliver_now
    end

    def create
      return nil unless user.push_tokens.present?
      todo_count = user.alerts.todo.count

      # ENG-4866
      # meta.merge!(badge_count: todo_count) if todo_count > 0

      push_event =
        PushEvent.create(
          user: user,
          title: title,
          body: body,
          event: event,
          priority: priority,
          push_rollup: push_rollup,
          meta: meta
        )
      push_rollup.enqueue_for_delivery(
        deliver_at: deliver_at,
        deliver_now: deliver_now
      )
      push_event
    end

    def push_rollup
      return @push_rollup if @push_rollup
      if no_rollup
        return @push_rollup = PushRollup.create(user_id: user.id, event: event)
      end

      @push_rollup =
        PushRollup.where(user_id: user.id, event: event).undelivered.first
      if @push_rollup.nil?
        @push_rollup = PushRollup.create(user_id: user.id, event: event)
      end
      @push_rollup
    end
  end
end
