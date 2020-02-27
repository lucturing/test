class AccountMailer < ApplicationMailer
  def fund_account(user:)
    @user = user
    mail(
      to: user.email,
      from: 'no-reply@askzeta.com',
      subject: "Fund your account"
    )
  end

  def first_transaction(user: user, account: account)
    @user = user
    @account = account
    mail(
      to: user.email,
      from: 'no-reply@askzeta.com',
      subject: "Zeta Perks"
    )
  end
end
