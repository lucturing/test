class TransferMailer < ApplicationMailer
  include RouteHelper

  def returned(transfer:, user:)
    @user = user
    @transfer = transfer
    return false unless transfer.creator == user
    return false unless transfer.error_category
    @cta_url = transfer_returned_url(transfer)

    if user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: 'TransferMailer',
        mailer: 'returned'
      )
    end
    headers['X-MC-Tags'] = 'check-deposit-returned'

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <no-reply@askzeta.com>',
      subject: 'Your transfer was returned'
    )
  end

  def error(transfer:, user:)
    @user = user
    @transfer = transfer
    return false unless transfer.creator == user

    @reason =
      if transfer.error_category == 'counterparty'
        'your linked account was pending verification'
      elsif transfer.error_category == 'funds'
        'there was not enough funds in the account'
      else
        'an error occurred'
      end
    @cta_url = transfer_errored_url(transfer)

    if user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: 'TransferMailer',
        mailer: 'error'
      )
    end
    headers['X-MC-Tags'] = 'check-deposit-error'

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <no-reply@askzeta.com>',
      subject: 'Your transfer was canceled'
    )
  end
end
