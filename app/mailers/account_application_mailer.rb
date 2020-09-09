class AccountApplicationMailer < ApplicationMailer
  def approved(user)
    @user = user
    headers['X-MC-Tags'] = 'account-approved'
    mail(
      to: user.delivery_email,
      from: 'Aditi, Zeta CEO <support@askzeta.com>',
      subject: 'Meet your new Zeta Joint Card & Joint Account'
    )
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'approved'
    )
  end

  def reminder(user)
    @user = user
    headers['X-MC-Tags'] = 'account-reminder'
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
    headers['X-MC-Tags'] = 'account-denied'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountApplicationMailer',
      mailer: 'rejected'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Support <support@askzeta.com>',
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
      from: 'Zeta Support <support@askzeta.com>',
      subject: 'Your Zeta Joint Card Application'
    )
  end
end
