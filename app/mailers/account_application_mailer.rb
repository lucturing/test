class AccountApplicationMailer < ApplicationMailer
  def approved(user)
    @user = user
    mail(
      to: user.delivery_email,
      from: 'Aditi, Zeta CEO <support@askzeta.com>',
      subject: 'Meet your new Shared Account'
    )
    @user = user
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'approved'
    )
  end

  def reminder(user)
    @user = user
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'reminder'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Team <support@askzeta.com>',
      subject: "You're on the verge of something great"
    )
  end

  def rejected(user)
    @user = user
    @user = user
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'declined'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Support <support@askzeta.com>',
      subject: 'Your account approval was denied'
    )
  end
end
