class UserMailer < ApplicationMailer
  include RouteHelper

  def two_factor_code(user:)
    @user = user
    if user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'two_factor_code'
      )
    end
    @cta_url = messages_url
    headers['X-MC-Tags'] = 'user-two-factor-code'
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Zeta: Two-Factor Authentication Code'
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
        mailer: 'profile_changed'
      )
    end
    headers['X-MC-Tags'] = 'user-profile-changed'
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta Account profile information was updated'
    )
  end

  def reset_password(user:)
    @user = user

    headers['X-MC-Tags'] = 'user-reset-password'
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'You asked to reset your password.'
    )
  end

  def july_tos_mailer(user:)
    @user = user
    headers['X-MC-Tags'] = 'tos-update-july-2023'
    if user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'july_2023_tos_update'
      )
    end
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Changes to our policies effective August 13th'
    )
  end
end
