class AccountMailer < ApplicationMailer
  def fund_account(user:)
    @user = user
    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: "A better life is waiting for you"
    )
  end

  def first_transaction(user:, account:)
    @user = user
    @account = account
    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: "Zeta Perks"
    )
  end

  def direct_deposit(user:, account:, no_attachment: false)
    @user = user
    @account = account

    unless no_attachment
      pdf_data = ERB.new(File.read("#{Rails.root}/app/views/pdfs/direct_deposit.html.erb")).result(binding)
      attachments["direct_deposit.pdf"] = WickedPdf.new.pdf_from_string(pdf_data)
    end

    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'Zeta Direct Deposit Form'
    )
  end
end
