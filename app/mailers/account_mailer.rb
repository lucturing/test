class AccountMailer < ApplicationMailer
  def fund_account(user:)
    @user = user
    mail(
      to: user.email,
      from: 'no-reply@askzeta.com',
      subject: "Fund your account"
    )
  end
end
