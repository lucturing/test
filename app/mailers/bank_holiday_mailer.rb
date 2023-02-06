class BankHolidayMailer < ApplicationMailer
  include RouteHelper

  def bank_holiday(user, date:)
    @user = user
    @holidate = date
    @cta_url = messages_url

    headers['X-MC-Tags'] = 'bank-holiday'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "#{date.strftime('%A')} is a bank holiday"
    )
  end
end
