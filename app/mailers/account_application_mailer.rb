class AccountApplicationMailer < ApplicationMailer
  def approved(user)
    @user = user
    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'Your Zeta Card account has been approved!'
    )
  end

  def reminder(user)
    @user = user
    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: "Reminder: Complete your Zeta Card application today!"
    )
  end

  def rejected(user)
    @user = user
    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: "Your account approval was denied"
    )
  end
end
