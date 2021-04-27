class AlertsPresenter
  attr_accessor :user, :context

  def initialize(user:, context: nil)
    @user = user
    @context = context
  end

  def present
    if rollup_feature_flag_enabled?
      return(
        scoped_alerts.order(updated_at: :desc).map do |alert|
          present_single(alert)
        end
      )
    end

    obj = []
    alert_types.map do |type|
      alerts = scoped_alerts.where(event: type).order(created_at: :desc)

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
    obj
  end

  def alert_types
    scoped_alerts.pluck(:event).uniq
  end

  def present_single(alert)
    return {} unless alert
    obj = alert.attributes.symbolize_keys.except(:user_id, :updated_at)
    obj.merge!(
      id: obj[:id].to_s,
      status: alert.status,
      ids: [alert.id],
      source: alert.source,
      cta: ::Alerts::Todo.cta_for(alert)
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
      source: alerts.sort_by(&:created_at).last.source,
      cta: ::Alerts::Todo.cta_for(last)
    )
  end

  def rollup_events
    %w[force-rollup new_comment new_admin_comment]
  end

  def rollup_title(alerts)
    case alerts.first&.event
    when 'force-rollup'
      'this is a forced rollup'
    when 'new_comment'
      'New Messages'
    when 'new_admin_comment'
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
    when 'new_admin_comment'
      "You have #{alerts.count} new messages"
    end
  end

  private

  def partner_name
    user.partner&.first_name || 'Your partner'
  end

  def scoped_alerts
    @scoped_alerts ||=
      if context.blank?
        user.alerts.active
      elsif context.in? %w[todo fyi]
        user.alerts.send(context.to_sym)
      end
  end

  def rollup_feature_flag_enabled?
    @rollup_feature_flag_enabled ||=
      ENV.fetch('FEATURE_ROLLUPS_V2', false) == 'true'
  end
end
