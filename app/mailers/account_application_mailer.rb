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

    @needs_funding = needs_funding
    headers['X-MC-Tags'] = 'account-approved'
    log_email(__callee__)

    mail(
      to: user.email,
      from: '"Aditi, CEO of Zeta" <concierge@askzeta.com>',
      subject: "You're Approved - Welcome to Zeta"
    )
  end

  def additional_approved(user:, account:)
    @user = user
    @account = account
    @cta_url = overview_url

    headers['X-MC-Tags'] = 'account-additional-approved'
    log_email(__callee__)

    mail(
      to: user.email,
      from: '"Aditi, CEO of Zeta" <concierge@askzeta.com>',
      subject: "You're Approved - Welcome to Zeta"
    )
  end

  def rejected_joint(user)
    @user = user
    @account_owner_names =
      if user.onboarding_partner.present?
        "#{user.first_name} and #{user.onboarding_partner.first_name}"
      else
        @user.first_name
      end

    headers['X-MC-Tags'] = 'account-denied'
    log_email(__callee__)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta Joint Account Application'
    )
  end

  def rejected_individual(user:)
    @user = user
    headers['X-MC-Tags'] = 'personal-account-rejected'
    log_email(__callee__)

    mail(
      to: @user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta Personal Account Application'
    )
  end

  def rejected_additional_owner(user:, account:)
    @user = user
    @account = account
    headers['X-MC-Tags'] = 'account-denied'
    log_email(__callee__)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta Joint Account Application'
    )
  end

  def rejected_companion(user:, account:, companion:)
    @user = user
    @account = account
    @companion = companion
    headers['X-MC-Tags'] = 'account-denied'
    log_email(__callee__)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Companion card application'
    )
  end

  def individual_account_approved(user:)
    @user = user
    headers['X-MC-Tags'] = 'individual-account-approved'
    if user.persisted?
      EmailLog.create(
        user:,
        email: user.email,
        mailer_class: 'AccountApplicationMailer',
        mailer: 'individual_account_approved'
      )
    end
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Welcome to your Zeta Personal Account'
    )
  end
end
