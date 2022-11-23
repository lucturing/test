class CardMailer < ApplicationMailer
  def sent(user:, account:)
    @user = user
    @team_name = account.team.name
    headers['X-MC-Tags'] = 'card-use-reminder'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'card_sent'
    )

    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta Joint Card is on its way!'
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
      to: user.delivery_email,
      from: 'Zeta Concierge <vip@askzeta.com>',
      subject: 'Your Zeta Joint Card is on its way!'
    )
  end
end
