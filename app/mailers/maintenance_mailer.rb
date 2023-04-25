class MaintenanceMailer < ApplicationMailer
  include RouteHelper

  def scheduled_maintenance(user:)
    @user = user
    if user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class,
        mailer: 'scheduled_maintenance'
      )
    end
    headers['X-MC-Tags'] = 'user-scheduled-maintenance'
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Scheduled Maintenance'
    )
  end
end
