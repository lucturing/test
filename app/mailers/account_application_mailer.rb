class AccountApplicationMailer < ApplicationMailer
  include RouteHelper

  def approved(user, account: nil, needs_funding: true)
    @user = user
    @cta_url = move_money_url

    latest_account = account || user.accounts.order(created_at: :desc).first
    @team_name =
      latest_account&.team&.name ||
        account.owners.map(&:last_name).uniq.join(' & ')
    log = latest_account&.referral_log
    @referrer_name = log&.referrer_name
    @referred_payout =
      cents_to_rounded_dollar_string(log&.referred_payout_in_cents) ||
        'referral'
    @from_affiliate = log&.referral_link&.owner&.is_a?(Affiliate)
    @pa

    @needs_funding = needs_funding
    headers['X-MC-Tags'] = 'account-approved'
    log_email(__callee__)

    mail(
      to: user.email,
      from: '"Aditi, CEO of Zeta" <hello@askzeta.com>',
      subject: "You're Approved - Welcome to Zeta"
    )
  end

  def rejected_joint(user)
    @user = user
    headers['X-MC-Tags'] = 'account-denied'
    log_email(__callee__)
    mail(
      to: user.email,
      from: 'Team Zeta <hello@askzeta.com>',
      subject: 'Your Zeta Account Application'
    )
  end

  def rejected_individual(user:)
    @user = user
    headers['X-MC-Tags'] = 'personal-account-rejected'
    log_email(__callee__)

    mail(
      to: @user.email,
      from: 'Team Zeta <hello@askzeta.com>',
      subject: 'Your Personal Zeta Account Application'
    )
  end

  def individual_account_approved(user:)
    @user = user
    headers['X-MC-Tags'] = 'individual-account-approved'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'individual_account_approved'
    )
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Welcome to your Zeta Personal Account'
    )
  end

  def log_email(mailer)
    if @user.is_a?(User) && @user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: self.class.name,
        mailer: mailer
      )
    end
  end
end
