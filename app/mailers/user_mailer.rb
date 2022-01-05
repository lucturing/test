class UserMailer < ApplicationMailer
  include RouteHelper

  def two_factor_code(user:)
    @user = user
    if user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'two_factor_code',
      )
    end
    headers['X-MC-Tags'] = 'user-two-factor-code'
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Two-Factor Authentication Code',
    )
  end

  def profile_changed(user:, fields:)
    @user = user
    @fields = fields
    if user.email == 'demo@askzeta.com' ||
         user.email == 'demo+partner@askzeta.com'
      return true
    end
    if user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'profile_changed',
      )
    end
    headers['X-MC-Tags'] = 'user-profile-changed'
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta Joint Cards profile information was updated',
    )
  end

  def reset_password(pfm_user:)
    @pfm_user = pfm_user

    headers['X-MC-Tags'] = 'user-reset-password'
    mail(
      to: pfm_user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'You asked to reset your password.',
    )
  end

  def partner_claimed(user:)
    @user = user
    if user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'partner_claimed',
      )
    end
    @cta_url = messages_url
    headers['X-MC-Tags'] = 'user-partner-claimed'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <hello@askzeta.com>',
      subject: "#{@user.partner&.first_name} has joined Zeta!",
    )
  end

  def welcome_part_two(user:)
    @user = user
    @cta_url = move_money_url
    if user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'welcome_part_two',
      )
    end
    headers['X-MC-Tags'] = 'user-welcome-2'
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <no-reply@askzeta.com>',
      subject: "Hi, I'm your Zeta Concierge",
    )
  end

  def birthday(user:)
    @user = user
    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'birthday',
      )
    end
    headers['X-MC-Tags'] = 'birthday'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'We remembered!',
    )
  end

  def anniversary(user:)
    @user = user
    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'anniversary',
      )
    end
    headers['X-MC-Tags'] = 'anniversary'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'To the best couple we know',
    )
  end
end
