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

  def enabled(user:, subscription:)
    unless subscription&.active?
      ErrorLog.create(
        message: 'Cannot send Zeta+ enabled email for disabled subscription',
        location: "#{self.class}#enabled",
        source: subscription,
        data: {
          user_id: user.id,
          subscription_id: subscription.id,
          subscription_plan_id: subscription.subscription_plan_id
        }
      )
      return false
    end

    @user = user
    @subscription = subscription
    @frequency = subscription.subscription_plan.frequency
    @pricing = subscription.amount_in_cents
    @trial_end_date = subscription.free_trial_ends_on
    @cta_url = zetaplus_url

    headers['X-MC-Tags'] = 'zeta-plus-enabled'

    log_email(user: user, mailer: __callee__)

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta+ Free Trial Starts Now!'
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
