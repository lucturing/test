class ZetaPlusMailer < ApplicationMailer
  include ApplicationHelper

  def trial_end_reminder(user:, subscription:)
    @user = user
    @subscription = subscription
    @individual = @subscription.teams.all?(&:individual?)
    @team_name = @subscription.billing_account.team.name

    headers['X-MC-Tags'] = 'zeta-plus-trial-end-reminder'

    if user.is_a? User
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject:
        "Your Zeta+ subscription starts on #{@subscription.first_billing_date.to_fs(:full_month_day)}"
    )
  end

  def _TEMP_correction_mailer(user:)
    @user = user

    if user.is_a? User
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'CORRECTION: Your Zeta+ subscription'
    )
  end
end
