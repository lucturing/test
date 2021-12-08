versions = {}
User
  .where(
    id:
      AnalyticsEvent
        .where(source: %w[ios android], created_at: 1.month.ago..Time.current)
        .distinct(:user_id)
        .pluck(:user_id)
  )
  .map do |user|
    last_event =
      user
        .analytics_events
        .where(source: %w[ios android])
        .order(:created_at)
        .last

    if last_event
      v = last_event.data['appVersion']
      if v
        if versions.has_key?(v)
          versions[v] << user.id
        else
          versions[v] = [user.id]
        end
      end
    else
      next
    end
  end
nil
