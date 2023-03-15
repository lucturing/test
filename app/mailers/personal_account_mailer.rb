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

  def allow_list_enabled(user:)
    @user = user
    headers['X-MC-Tags'] = 'personal-account-ready'
    log_email(__callee__)

    mail(
      to: @user.delivery_email,
      from: 'Team Zeta <support@askzeta.com>',
      subject: 'Your Personal Account is ready!'
    )
  end

  def allow_list_reminder(user:)
    @user = user
    headers['X-MC-Tags'] = 'personal-account-reminder'
    log_email(__callee__)

    mail(
      to: @user.delivery_email,
      from: 'Team Zeta <support@askzeta.com>',
      subject: "Don't forget about your Zeta Personal Account"
    )
  end

  private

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
