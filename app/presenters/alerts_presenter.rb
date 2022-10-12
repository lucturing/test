class AlertsPresenter
  attr_accessor :user, :app_version, :team, :page, :per_page

  def initialize(user:, app_version: nil, team: nil, page: nil, per_page: nil)
    @user = user
    @app_version = app_version
    @team = team
    @page = page
    @per_page = per_page
  end

  def present
    if alerts_v2_supported?
      return scoped_alerts.map { |alert| present_single(alert) }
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
    obj =
      alert.attributes.symbolize_keys.except(
        :user_id,
        :updated_at,
        :deleted_at,
        :context
      )
    obj.merge!(
      id: obj[:id].to_s,
      status: alert.status,
      ids: [alert.id],
      source: alert.source,
      team: alert.team,
      cta: alert.cta,
      alert_context: alert.alert_context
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

  def alerts_v2_supported?
    @alerts_v2_supported ||=
      Users::AppVersionGate.new(
        required_version: ENV['ALERTS_V2_MIN_APP_VERSION'],
        user_version: app_version
      ).access_permitted?
  end

  def partner_name
    user.partner&.first_name || 'Your partner'
  end

  def scoped_alerts
    return @scoped_alerts if @scoped_alerts

    @scoped_alerts =
      if alerts_v2_supported?
        user
          .alerts
          .preload(:source)
          .todo
          .without_archived_team
          .or(user.alerts.without_archived_team.fyi)
          .where(created_at: 90.days.ago..Time.current)
          .order(created_at: :desc)
      else
        user.alerts.without_archived_team.preload(:source).active
      end

    if page && per_page
      @scoped_alerts = @scoped_alerts.paginate(page: page, per_page: per_page)
    end
    if team
      # all responses yield alerts for the team, or 'global' alerts where team is nil
      @scoped_alerts = @scoped_alerts.where(team: [team, nil])
    end
    @scoped_alerts
  end
end
