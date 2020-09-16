class UserMailer < ApplicationMailer
  include RouteHelper

  def profile_changed(user:, fields:)
    @user = user
    @fields = fields
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'UserMailer',
      mailer: 'profile_changed'
    )
    headers['X-MC-Tags'] = 'user-profile-changed'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta profile information was changed'
    )
  end

  def reset_password(user:)
    @user = user
    if user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'reset_password'
      )
    end
    headers['X-MC-Tags'] = 'user-reset-password'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'You asked to reset your password.'
    )
  end

  def partner_claimed(user:)
    @user = user
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'UserMailer',
      mailer: 'partner_claimed'
    )
    @cta_url = messages_url
    headers['X-MC-Tags'] = 'user-partner-claimed'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: "#{@user.partner&.first_name} has joined Zeta!"
    )
  end

  def welcome_part_two(user:)
    @user = user

    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'UserMailer',
      mailer: 'welcome_part_two'
    )
    headers['X-MC-Tags'] = 'user-welcome-2'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Banking for two'
    )
  end

  def verify(user:)
    @user = user

    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'UserMailer',
      mailer: 'verify'
    )
    headers['X-MC-Tags'] = 'user-verify'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Verify your email'
    )
  end
end
