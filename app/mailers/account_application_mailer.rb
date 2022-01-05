class AccountApplicationMailer < ApplicationMailer
  include RouteHelper

  def approved(user)
    @user = user
    @cta_url = move_money_url
    headers['X-MC-Tags'] = 'account-approved'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'AccountApplicationMailer',
        mailer: 'approved',
      )
    end
    mail(
      to: user.delivery_email,
      from: 'Aditi, CEO of Zeta <hello@askzeta.com>',
      subject: 'Meet your new Zeta Joint Card & Joint Account',
    )
  end

  def reminder(user)
    @user = user
    @cta_url = overview_url
    headers['X-MC-Tags'] = 'account-reminder'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'reminder',
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: "You're on the verge of something great",
    )
  end

  def first_reminder(user)
    @user = user
    @cta_url = overview_url
    headers['X-MC-Tags'] = 'first-account-application-reminder'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'first_reminder',
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: "Don't forget about Zeta Joint Cards",
    )
  end

  def rejected(user)
    @user = user
    headers['X-MC-Tags'] = 'account-denied'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'rejected',
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <hello@askzeta.com>',
      subject: 'Your Zeta Joint Card Application',
    )
  end

  def equifax_rejected(user)
    @user = user
    headers['X-MC-Tags'] = 'account-equifax-denied'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'equifax_rejected',
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta Joint Card Application',
    )
  end

  def invalid_id_rejected(user)
    @user = user
    headers['X-MC-Tags'] = 'invalid-id-denied'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'invalid_id_rejected',
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta Joint Card Application',
    )
  end
end
