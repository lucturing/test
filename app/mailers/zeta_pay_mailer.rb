class ZetaPayMailer < ApplicationMailer
  include RouteHelper

  def received(payee:, payer:, transaction:)
    @payee = payee
    @payer = payer
    @transaction = transaction
    headers['X-MC-Tags'] = 'zeta-pay-received'
    if payee.is_a? User
      EmailLog.create(
        user: payee,
        email: payee.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end
    mail(
      to: payee.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject:
        "#{payer.name} paid you #{
          cents_to_dollars_string(transaction.amount_in_cents)
        } on Zeta"
    )
  end
end
