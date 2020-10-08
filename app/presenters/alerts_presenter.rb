class AlertsPresenter
  attr_accessor :user

  def initialize(user:)
    @user = user
  end

  def present
    obj = []
    alert_types.map do |type|
      alerts = user.alerts.active.where(event: type).order(created_at: :desc)

      if alerts.one?
        p = present_single(alerts.first)
        obj << p if p != {}
      elsif alerts.present?
        if alerts.first.event.in?(rollup_events)
          p = present_rollup(alerts)
          obj << p if p
        else
          alerts.map do |alert|
            p = present_single(alert)
            obj << p if p != {}
          end
        end
      end
    end
    quote = random_quote
    obj << quote if quote

    obj
  end

  def alert_types
    user.alerts.active.pluck(:event).uniq
  end

  def present_single(alert)
    return {} unless alert
    obj = alert.attributes.symbolize_keys.except(:user_id, :updated_at)
    obj.merge!(
      id: obj[:id].to_s,
      status: alert.status,
      ids: [alert.id],
      source: alert.source
    )
  end

  def present_rollup(alerts)
    return {} unless alerts.present?
    last = alerts.sort_by(&:created_at).last
    obj = last.attributes.symbolize_keys.except(:id, :user_id, :updated_at)
    ids = alerts.map(&:id).sort
    obj.merge!(
      id: ids.join(','),
      ids: ids,
      status: last.status,
      title: rollup_title(alerts),
      subtitle: rollup_subtitle(alerts),
      source: alerts.sort_by(&:created_at).last.source
    )
  end

  def rollup_events
    %w[force-rollup new_comment]
  end

  def rollup_title(alerts)
    case alerts.first&.event
    when 'force-rollup'
      'this is a forced rollup'
    when 'new_comment'
      'New Messages'
    else
      alerts.first&.title
    end
  end

  def rollup_subtitle(alerts)
    case alerts.first&.event
    when 'force-rollup'
      'this is a forced rollup'
    when 'new_comment'
      "You have #{alerts.count} new messages"
    end
  end

  def random_quote
    quote = Quote.offset(rand(Quote.count)).first
    return nil unless quote
    OpenStruct.new(
      id: nil,
      ids: nil,
      title: quote&.title,
      subtitle: quote&.author,
      event: 'quote',
      source: nil,
      source_id: nil,
      source_type: nil,
      status: 'active'
    )
  end

  private

  def partner_name
    user.partner&.first_name || 'Your partner'
  end
end
