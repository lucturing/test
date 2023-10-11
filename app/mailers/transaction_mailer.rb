class TransactionMailer < ApplicationMailer
  def refund(user:, transaction:)
    @user = user
    @transaction = transaction
    @cta_url = messages_url
    @vendor_name = transaction.name
    @amount = cents_to_dollars_string(transaction.amount_in_cents.abs)
    @refund_date = transaction.occurred_at.strftime('%B %d, %Y')
    @card_name =
      "#{transaction.card.user.first_name.possessive} #{transaction.card.modality.capitalize} Card"

    subject = 'You received a refund'
    headers['X-MC-Tags'] = 'refund-transaction-notification'
    if @user.is_a?(User) && @user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__.to_s
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end
end
