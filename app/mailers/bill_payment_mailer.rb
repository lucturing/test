class BillPaymentMailer < ApplicationMailer
  def counterparty_notification(bill_payment:, admin_preview: false)
    bill = bill_payment.bill
    @bill_payment = bill_payment
    @counterparty = bill.counterparty
    @user = bill.creator

    return false unless @counterparty.email.present? || admin_preview

    headers['X-MC-Tags'] = 'bill-payment-sent-recipient'
    EmailLog.create(
      user: @user,
      email: @counterparty.email,
      mailer_class: 'BillPaymentMailer',
      mailer: 'counterparty_notification'
    )

    mail(
      to: @counterparty.delivery_email,
      from: "#{@user.name} via Zeta <hello@askzeta.com>",
      subject: 'Your payment is on the way.'
    )
  end
end
