class AutomationPlusMailer < ApplicationMailer
  include ApplicationHelper
  include RouteHelper

  def payday_automation_failed(user:, payday_instance:)
    @user = user
    @payday_instance = payday_instance
    @paycheck = payday_instance.paycheck
    @cta_url = show_paycheck_automation_url(payday_instance)
    @stream_name =
      @paycheck.recurring_item_stream&.merchant_name || @paycheck.name

    headers['X-MC-Tags'] = 'payday-automation-failed'

    if user&.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'AccountMailer',
        mailer: 'direct_deposit'
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "Your #{@paycheck.name} automation failed"
    )
  end
end
