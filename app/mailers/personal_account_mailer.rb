class PersonalAccountMailer < ApplicationMailer
  def rejected(user:)
    @user = user
    headers['X-MC-Tags'] = 'personal-account-rejected'
    log_email(__callee__)

    mail(
      to: @user.delivery_email,
      from: 'Team Zeta <hello@askzeta.com>',
      subject: 'Your Personal Zeta Account Application'
    )
  end

  def log_email(mailer)
    if @user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: self.class.name,
        mailer: mailer
      )
    end
  end
end
