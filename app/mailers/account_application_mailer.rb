class AccountApplicationMailer < ApplicationMailer
  include RouteHelper

  def approved(user, account: nil)
    latest_account = account || user.accounts.order(created_at: :desc).first
    @user = user
    @cta_url = move_money_url
    @team_name =
      latest_account&.team&.name ||
        [user, *user.partners].map(&:last_name).uniq.join(' & ')
    log = latest_account&.referral_log
    @referrer_name = log&.referrer_name
    @referred_payout =
      cents_to_rounded_dollar_string(log&.referred_payout_in_cents) ||
        'referral'
    @from_affiliate =
      begin
        log&.referral_link&.owner&.is_a?(Affiliate)
      rescue StandardError
        false
      end
    headers['X-MC-Tags'] = 'account-approved'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'AccountApplicationMailer',
        mailer: 'approved'
      )
    end
    mail(
      to: user.delivery_email,
      from: '"Aditi, CEO of Zeta" <hello@askzeta.com>',
      subject: 'Meet your new Zeta Joint Card & Joint Account'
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
      mailer: 'reminder'
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: "You're on the verge of something great"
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
      mailer: 'first_reminder'
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: "Don't forget about Zeta Joint Cards"
    )
  end

  def rejected(user)
    @user = user
    headers['X-MC-Tags'] = 'account-denied'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'rejected'
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <hello@askzeta.com>',
      subject: 'Your Zeta Joint Card Application'
    )
  end

  def equifax_rejected(user)
    @user = user
    headers['X-MC-Tags'] = 'account-equifax-denied'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'equifax_rejected'
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta Joint Card Application'
    )
  end

  def invalid_id_rejected(user)
    @user = user
    headers['X-MC-Tags'] = 'invalid-id-denied'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'invalid_id_rejected'
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta Joint Card Application'
    )
  end
end
