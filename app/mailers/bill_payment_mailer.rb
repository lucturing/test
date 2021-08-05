class BillPaymentMailer < ApplicationMailer
  def counterparty_notification(bill_payment:, admin_preview: false)
    @bill_payment = bill_payment
    @counterparty = bill_payment.bill_counterparty
    @user = bill_payment.creator

    return false unless @counterparty.email.present? || admin_preview == true

    headers['X-MC-Tags'] = 'bill-payment-sent-recipient'
    EmailLog.create(
      user: @user,
      email: @counterparty.email,
      mailer_class: 'BillPaymentMailer',
      mailer: 'counterparty_notification'
    )

    mail(
      to: @counterparty.delivery_email,
      from: "#{@user.name} via askzeta.com <no-reply@askzeta.com>",
      subject: 'Your payment is on the way.'
    )
  end
end
