class CardMailer < ApplicationMailer
  def use_card_reminder(user:)
    @user = user
    headers['X-MC-Tags'] = 'card-use-reminder'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'use_card_reminder'
    )

    mail(
      to: user.delivery_email,
      from: 'Jess from Zeta <support@askzeta.com>',
      subject: 'Quick Question'
    )
  end
end
