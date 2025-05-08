class UserMailer < ApplicationMailer
  include RouteHelper

  def two_factor_code(user:)
    @user = user
    if user.persisted?
      EmailLog.create(
        user:,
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
        user:,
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
        user:,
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

  def sunset_with_funds(user:)
    @user = user
    if user.persisted?
      EmailLog.create(
        user:,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'sunset_with_funds'
      )
    end
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Zeta is shutting down'
    )
  end

  def sunset_without_funds(user:)
    @user = user
    if user.persisted?
      EmailLog.create(
        user:,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'sunset_without_funds'
      )
    end
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Zeta is shutting down and your account is being closed in the next 48 hours'
    )
  end

  def sunset_reminder(user:)
    @user = user
    if user.persisted?
      EmailLog.create(
        user:,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'sunset_reminder'
      )
    end
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta Account is scheduled to close tomorrow'
    )
  end

  def account_was_sunset(user:)
    @user = user
    if user.persisted?
      EmailLog.create(
        user:,
        email: user.email,
        mailer_class: 'UserMailer',
        mailer: 'account_was_sunset'
      )
    end
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your account is closing'
    )
  end
end
