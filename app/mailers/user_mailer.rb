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
    headers['X-MC-Tags'] = 'user-two-factor-code'
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Two-Factor Authentication Code'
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
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta Joint Cards profile information was updated'
    )
  end

  def reset_password(pfm_user:)
    @pfm_user = pfm_user

    headers['X-MC-Tags'] = 'user-reset-password'
    mail(
      to: pfm_user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'You asked to reset your password.'
    )
  end
end
