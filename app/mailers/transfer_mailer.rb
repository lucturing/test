class TransferMailer < ApplicationMailer
  helper Helpers::TransferHelper

  def reminder(transfers:, user:)
    @transfers = transfers.map { |t| Payment.new(payment: t) }
    @user = user
    @cta_url = move_money_url

    if @user.is_a?(User) && @user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.delivery_email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    headers['X-MC-Tags'] = 'recurring-payment-reminder'
    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject:
        "Reminder: Your scheduled #{'payment'.pluralize(@transfers.count)} will process tomorrow"
    )
  end

  def returned(transfer:, user:, admin_preview: false)
    @user = user
    @transfer = transfer
    return false unless transfer.creator == user || admin_preview
    return false unless transfer.error_category || admin_preview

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
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your transfer was returned'
    )
  end

  def refunded(transfer:, user:, admin_preview: false)
    @user = user
    @transfer = transfer
    return false unless transfer.check?
    return false unless transfer.creator == user || admin_preview
    return false unless transfer.error_category || admin_preview

    @cta_url = transfer_returned_url(transfer)

    if user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: 'TransferMailer',
        mailer: 'transfer_refunded'
      )
    end
    headers['X-MC-Tags'] = 'transfer-refunded'

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your payment was canceled'
    )
  end

  def cashed(transfer:, user:, admin_preview: false)
    @user = user
    @transfer = transfer
    @active_referral_slug =
      user.referral_links.where(deactivated_at: nil).last.slug
    return false unless transfer.check?
    return false unless transfer.creator == user || admin_preview
    return false unless transfer.error_category || admin_preview

    @cta_url = show_transfer_url(transfer)

    if user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: 'TransferMailer',
        mailer: 'cashed'
      )
    end
    headers['X-MC-Tags'] = 'transfer-cashed'

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your check was cashed'
    )
  end

  def error(transfer:, user:, admin_preview: false)
    @user = user
    @transfer = transfer
    return false unless transfer.creator == user || admin_preview

    @reason =
      if @transfer.cancelation_code == Transfer::PLAID_AUTO_VERIF_FAILED_CODE
        'we need more time to verify your linked account'
      elsif @transfer.cancelation_code ==
            Transfer::PLAID_MANUAL_VERIF_FAILED_CODE
        'you need to verify your linked account'
      elsif @transfer.cancelation_code == Transfer::NSF_FAILED_CODE
        'there were not enough funds in your linked account'
      elsif @transfer.cancelation_code ==
            Transfer::COUNTERPARTY_BLACKLISTED_CODE
        'there was a problem with your linked account'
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
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your transfer was canceled'
    )
  end

  def digest(digest:)
    @digest = digest
    @user = digest.user
    @cta_url = transfers_url
    @active_referral_slug =
      digest.user.referral_links.where(deactivated_at: nil).last.slug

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
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def counterparty_notification(transfer:, admin_preview: false)
    @transfer = transfer
    @user = transfer.creator
    @counterparty = transfer.to

    return false unless @counterparty.email.present? || admin_preview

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
      from: "#{@user.name} via Zeta <hello@askzeta.com>",
      subject: 'Your payment is on the way.'
    )
  end
end
