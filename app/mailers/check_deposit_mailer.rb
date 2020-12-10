class CheckDepositMailer < ApplicationMailer
  include RouteHelper

  def returned(check_deposit:, user:)
    @user = user
    @check_deposit = check_deposit
    @cta_url = check_deposit_url(check_deposit)

    EmailLog.create(
      user: @user,
      email: @user.email,
      mailer_class: 'CheckDepositMailer',
      mailer: 'returned'
    )
    headers['X-MC-Tags'] = 'check-deposit-returned'
    name =
      if check_deposit.creator.first_name.last == 2
        "#{check_deposit.creator.first_name}'"
      else
        "#{check_deposit.creator.first_name}'s"
      end

    subject =
      if check_deposit.creator_id == user.id
        'Your check was returned by the issuing bank'
      else
        "#{name} check was returned by the issuing bank"
      end

    mail(
      to: @user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: subject
    )
  end

  def error(check_deposit:, user:)
    @user = user
    @check_deposit = check_deposit
    @cta_url = check_deposit_url(check_deposit)

    EmailLog.create(
      user: @user,
      email: @user.email,
      mailer_class: 'CheckDepositMailer',
      mailer: 'error'
    )
    headers['X-MC-Tags'] = 'check-deposit-error'
    name =
      if check_deposit.creator.first_name.last == 2
        "#{check_deposit.creator.first_name}'"
      else
        "#{check_deposit.creator.first_name}'s"
      end

    subject =
      if check_deposit.creator_id == user.id
        'Your check was could not be deposited'
      else
        "#{name} check could not be deposited"
      end

    mail(
      to: @user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: subject
    )
  end
end
