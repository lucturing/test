class CompanionMailer < ApplicationMailer
  def companion_added(user:, account:, companion:)
    @user = user
    @companion = companion
    @account = account
    @cta_url = manage_account_url(account.id)
    @referral_url = user.referral_share_link

    headers['X-MC-Tags'] = 'companion-added'

    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'New Companion added to your Zeta Account'
    )
  end

  def card_issued(user:, account:, companion:)
    @user = user
    @companion = companion
    @account = account
    @cta_url = messages_url

    headers['X-MC-Tags'] = 'companion-card-issued'

    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject:
        "#{companion.first_name.possessive} Companion card is on the way!"
    )
  end

  def card_added_to_wallet(user:, card:, digital_wallet_token:)
    @user = user
    @card = card
    @digital_wallet_token = digital_wallet_token
    @cta_url = cards_url

    headers['X-MC-Tags'] = 'companion-card-added-to-wallet'

    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Companion card has been added to a new digital wallet'
    )
  end
end
