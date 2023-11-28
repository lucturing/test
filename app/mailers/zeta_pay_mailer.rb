class ZetaPayMailer < ApplicationMailer
  include RouteHelper

  def received(payee:, payer:, transaction:)
    @payee = payee
    @payer = payer
    @transaction = transaction
    headers['X-MC-Tags'] = 'zeta-pay-received'
    log_email(__callee__.to_s)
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
