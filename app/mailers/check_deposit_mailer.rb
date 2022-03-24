class CheckDepositMailer < ApplicationMailer
  include RouteHelper
  include ApplicationHelper

  def pending(check_deposit:, user:)
    @user = user
    @check_deposit = check_deposit
    @cta_url = check_deposit_url(check_deposit)
    @is_creator = check_deposit.creator_id == user.id
    @creator_possessive =
      @is_creator ? 'your' : @check_deposit.creator.first_name.possessive
    if user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: 'CheckDepositMailer',
        mailer: 'pending'
      )
    end
    headers['X-MC-Tags'] = 'check-deposit-pending'

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "We received #{@creator_possessive} check"
    )
  end

  def submitted(check_deposit:, user:)
    @user = user
    @check_deposit = check_deposit
    @cta_url = check_deposit_url(check_deposit)
    @is_creator = check_deposit.creator_id == user.id
    @creator_possessive =
      @is_creator ? 'your' : @check_deposit.creator.first_name.possessive
    if user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: 'CheckDepositMailer',
        mailer: 'submitted'
      )
    end
    headers['X-MC-Tags'] = 'check-deposit-submitted'

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "#{@creator_possessive.capitalize} check was submitted"
    )
  end

  def returned(check_deposit:, user:)
    @user = user
    @check_deposit = check_deposit
    @cta_url = check_deposit_returned_url(check_deposit)

    if user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: 'CheckDepositMailer',
        mailer: 'returned'
      )
    end
    headers['X-MC-Tags'] = 'check-deposit-returned'

    subject =
      if check_deposit.creator_id == user.id
        'Your check was returned'
      else
        "#{possessive(check_deposit.creator.first_name)} check was returned"
      end

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def error(check_deposit:, user:)
    @user = user
    @check_deposit = check_deposit
    @cta_url = check_deposit_errored_url(check_deposit)

    if user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: 'CheckDepositMailer',
        mailer: 'error'
      )
    end
    headers['X-MC-Tags'] = 'check-deposit-error'
    name =
      if check_deposit.creator.first_name.last == 2
        "#{check_deposit.creator.first_name}'"
      else
        "#{check_deposit.creator.first_name}'s"
      end

    subject =
      if check_deposit.creator_id == user.id
        'Your check was canceled'
      else
        "#{name} check was canceled"
      end

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end
end
