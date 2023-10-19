class MaintenanceMailer < ApplicationMailer
  include RouteHelper

  def scheduled_maintenance(user:, date:, start_time:, end_time:)
    @user = user
    @date = date.to_fs(:month_day_and_year)
    @start_time = start_time
    @end_time = end_time
    @cta_url = messages_url

    log_email(__callee__.to_s)

    headers['X-MC-Tags'] = 'user-scheduled-maintenance'

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "Scheduled maintenance on #{@date}"
    )
  end
end
