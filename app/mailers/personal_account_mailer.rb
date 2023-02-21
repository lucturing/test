class PersonalAccountMailer < ApplicationMailer
  def allow_list_enabled(user:)
    @user = user
    headers['X-MC-Tags'] = 'personal-account-ready'

    if @user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    mail(
      to: @user.delivery_email,
      from: 'Team Zeta <support@askzeta.com>',
      subject: 'Your Personal Account is ready!'
    )
  end

  def allow_list_reminder(user:)
    @user = user
    headers['X-MC-Tags'] = 'personal-account-reminder'

    if @user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    mail(
      to: @user.delivery_email,
      from: 'Team Zeta <support@askzeta.com>',
      subject: "Don't forget about your Zeta Personal Account"
    )
  end
end
