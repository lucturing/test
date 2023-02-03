class AccountApplicationMailer < ApplicationMailer
  include RouteHelper

  def bank_holiday(user, date:)
    @user = user
    @holidate = date

    headers['X-MC-Tags'] = 'bank-holiday'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    mail(to: user.delivery_email, from: '--', subject: '--')
  end
end
