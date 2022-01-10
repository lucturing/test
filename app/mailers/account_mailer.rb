class AccountMailer < ApplicationMailer
  include RouteHelper

  def fund_account(user:)
    @user = user
    @cta_url = move_money_url
    headers['X-MC-Tags'] = 'account-fund'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'fund_account'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <vip@askzeta.com>',
      subject: 'A better financial life is waiting for you'
    )
  end

  def fund_account_reminder(user:)
    @user = user
    @cta_url = move_money_url
    headers['X-MC-Tags'] = 'account-fund-reminder'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'fund_account_reminder'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <vip@askzeta.com>',
      subject: "Don't forget about Zeta Joint Cards"
    )
  end

  def direct_deposit(user:, account:, no_attachment: false, admin: nil)
    @user = user
    @account = account
    headers['X-MC-Tags'] = 'direct-deposit-form'
    EmailLog.create(
      user: user,
      email: (admin ? admin.email : user.email),
      mailer_class: 'AccountMailer',
      mailer: 'direct_deposit'
    )

    unless no_attachment
      pdf_data =
        ERB
          .new(
            File.read("#{Rails.root}/app/views/pdfs/direct_deposit.html.erb")
          )
          .result(binding)
      attachments['direct_deposit.pdf'] =
        WickedPdf.new.pdf_from_string(pdf_data)
    end

    mail(
      to: (admin ? admin.email : user.delivery_email),
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Zeta Direct Deposit Form'
    )
  end

  def monthly_statement(user:, statement:)
    @user = user
    @statement = statement
    @cta_url = statements_url
    headers['X-MC-Tags'] = 'monthly-statement'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'monthly_statement'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject:
        "#{
          statement.date.strftime('%B')
        } Monthly Statement for your Zeta Joint Card"
    )
  end

  def close_account(user:, account:)
    @user = user
    @account = account
    @closer_name =
      if account.close_requester&.id == user.id
        'your'
      else
        if @account.close_requester&.first_name&.last == 's'
          "#{@account.close_requester&.first_name}'"
        else
          "#{@account.close_requester&.first_name}'s"
        end
      end
    headers['X-MC-Tags'] = 'close-account'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'close_account'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your request to close your account'
    )
  end

  def account_close_warning(user:, account:)
    @user = user
    @account = account
    headers['X-MC-Tags'] = 'account-close-warning'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'account_close_warning'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Are you still interested in the Zeta Joint Card?'
    )
  end

  def locked(user:)
    headers['X-MC-Tags'] = 'account-locked'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'account_locked'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <vip@askzeta.com>',
      subject: 'Your Zeta Joint Cards Account Requires Attention'
    )
  end

  def unlocked(user:)
    headers['X-MC-Tags'] = 'account-unlocked'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'account_unlocked'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge  <vip@askzeta.com>',
      subject: 'Your Zeta Joint Cards Account Requires Attention'
    )
  end

  def overdrawn_reminder(user:)
    @user = user
    headers['X-MC-Tags'] = 'overdrawn-reminder'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'overdrawn_reminder'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge  <vip@askzeta.com>',
      subject: 'Your account balance is below $0'
    )
  end

  def january_downtime(user:)
    @user = user
    headers['X-MC-Tags'] = 'downtime-january-2022'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'january_downtime'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Scheduled Maintenance on January 3rd, 2022'
    )
  end
end
