class TransferMailer < ApplicationMailer
  def returned(transfer:, user:, admin_preview: false)
    @user = user
    @transfer = transfer
    return false unless transfer.creator == user || admin_preview == true
    return false unless transfer.error_category || admin_preview == true
    @cta_url = transfer_returned_url(transfer)

    if user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: 'TransferMailer',
        mailer: 'transfer_returned'
      )
    end
    headers['X-MC-Tags'] = 'transfer-returned'

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <no-reply@askzeta.com>',
      subject: 'Your transfer was returned'
    )
  end

  def error(transfer:, user:, admin_preview: false)
    @user = user
    @transfer = transfer
    return false unless transfer.creator == user || admin_preview == true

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
        mailer: 'transfer_error'
      )
    end
    headers['X-MC-Tags'] = 'transfer-error'

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <no-reply@askzeta.com>',
      subject: 'Your transfer was canceled'
    )
  end

  def digest(digest:)
    @digest = digest
    @user = digest.user
    @cta_url = transfers_url

    if @user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: 'TransferMailer',
        mailer: 'digest'
      )
    end
    headers['X-MC-Tags'] = 'transfer-digest'

    subject =
      if digest.transfers.pluck(:from_type).uniq == %w[Counterparty]
        if digest.transfers.length > 1
          'Your deposits are on their way'
        else
          'Your deposit is on its way'
        end
      else
        if digest.transfers.length > 1
          'Your transfers are on their way'
        else
          'Your transfer is on its way'
        end
      end

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <no-reply@askzeta.com>',
      subject: subject
    )
  end

  def counterparty_notification(transfer:, admin_preview: false)
    @transfer = transfer
    @user = transfer.creator
    @counterparty = transfer.to

    return false unless @counterparty.email.present? || admin_preview == true

    if @user.persisted?
      EmailLog.create(
        user: @user,
        email: @counterparty.email,
        mailer_class: 'TransferMailer',
        mailer: 'counterparty_notification'
      )
    end
    headers['X-MC-Tags'] = 'transfer-counterparty-notification'

    mail(
      to: @counterparty.delivery_email,
      from: "#{@user.name} via askzeta.com <no-reply@askzeta.com>",
      subject: 'Your payment is on the way.'
    )
  end
end
