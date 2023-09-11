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
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'card_sent'
    )

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def sent_reminder(user:)
    @user = user
    headers['X-MC-Tags'] = 'card-sent-reminder'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'sent_reminder'
    )

    mail(
      to: user.email,
      from: 'Zeta Concierge <vip@askzeta.com>',
      subject: 'Your Zeta card should be there soon'
    )
  end
end
