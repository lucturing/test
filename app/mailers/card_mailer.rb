class CardMailer < ApplicationMailer
  def sent(user:, account:)
    @user = user
    @account = account
    @cta_url = update_address_url
    subject =
      if @account.joint?
        'Your Zeta Joint Card is on its way!'
      else
        'Your Zeta Card is on its way!'
      end
    headers['X-MC-Tags'] = 'card-use-reminder'
    log_email(__callee__)

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def sent_reminder(user:)
    @user = user
    headers['X-MC-Tags'] = 'card-sent-reminder'
    log_email(__callee__)

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta card should be there soon'
    )
  end

  def added_to_wallet(user:, digital_wallet_token:)
    @user = user
    @digital_wallet_token = digital_wallet_token
    @card = digital_wallet_token.card
    @account = @card.account
    @cta_url = cards_url(@card)

    headers['X-MC-Tags'] = 'card-added-to-wallet'
    log_email(__callee__)

    mail(
      subject:
        "Your #{@account.joint? ? 'Joint' : 'Personal'} Zeta card was successfully added to #{
          @digital_wallet_token.humanized_wallet_name
        }.",
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>'
    )
  end
end
