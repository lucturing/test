class AccountMailer < ApplicationMailer
  include RouteHelper
  include ApplicationHelper

  def direct_deposit(user:, account:, no_attachment: false, admin: nil)
    @user = user
    @account = account
    @referral_url = user.referral_share_link
    headers['X-MC-Tags'] = 'direct-deposit-form'
    log_email(__callee__.to_s)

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
      to: (admin ? admin.email : user.email),
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Zeta Direct Deposit Form'
    )
  end

  def tax_1099(user:)
    @user = user
    @cta_url = statements_url
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your 1099-INT form is available'
    )
  end

  def tax_address_confirmation(user:)
    @user = user
    @cta_url = update_address_url
    @referral_url = user.referral_share_link
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Confirm your address for your tax forms before Dec 31st'
    )
  end

  def monthly_statement(user:, date:)
    @user = user
    @referral_url = user.referral_share_link
    teams = user.active_teams.with_open_accounts
    @team_count = teams.count
    names = teams.joint.map { |t| "Team #{t.name}" }
    names << 'your personal account' if teams.individual.exists?
    @team_names = names.to_sentence
    @cta_url = statements_url
    headers['X-MC-Tags'] = 'monthly-statement'
    log_email(__callee__.to_s)

    mail(
      to: user.email,
      from: 'Zeta Concierge <support@askzeta.com>',
      subject:
        "#{
          date.strftime('%B')
        } Monthly Statement for your Zeta #{'account'.pluralize(user.active_teams.with_open_accounts.count)}"
    )
  end

  def close_inactive_account(user:, account:)
    @user = user
    @account = account
    @team_name = account.team.name

    headers['X-MC-Tags'] = 'close-inactive-account'

    if user&.persisted?
      EmailLog.create(
        user:,
        email: user.email,
        mailer_class: 'AccountMailer',
        mailer: 'close_inactive_account'
      )
    end
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "Your #{@team_name} account is closing"
    )
  end

  def close_account(user:, account:)
    @user = user
    @account = account
    @team_name = account.team&.name
    @closer_name =
      if account.close_requester&.id == user.id
        'your'
      elsif @account.close_requester&.first_name&.last == 's'
        "#{@account.close_requester&.first_name}'"
      else
        "#{@account.close_requester&.first_name}'s"
      end
    @cta_url = messages_url
    headers['X-MC-Tags'] = 'close-account'
    if user&.persisted?
      EmailLog.create(
        user:,
        email: user.email,
        mailer_class: 'AccountMailer',
        mailer: 'close_account'
      )
    end
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your request to close your account'
    )
  end

  def account_close_warning(user:, account:)
    @user = user
    @account = account
    headers['X-MC-Tags'] = 'account-close-warning'
    EmailLog.create(
      user:,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'account_close_warning'
    )
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Are you still interested in your Zeta Account?'
    )
  end

  def unfunded_account_closure_warning(user:, account:)
    @user = user
    @account_closure_date = Date.parse('2024-05-06')
    @account = account
    @cta_url = overview_url
    headers['X-MC-Tags'] = 'unfunded-account-closure-warning'
    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "Your #{@account.team.name} account is scheduled to close"
    )
  end

  def locked(user:)
    headers['X-MC-Tags'] = 'account-locked'
    @user = user
    @cta_url = overview_url

    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your account has been locked'
    )
  end

  def unlocked(user:)
    headers['X-MC-Tags'] = 'account-unlocked'
    @user = user
    @cta_url = overview_url

    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your account has been unlocked'
    )
  end

  def overdrawn_reminder(user:, account:)
    @user = user
    @account = account
    @team_name = account.team.name
    @cta_url = transfers_url

    headers['X-MC-Tags'] = 'overdrawn-reminder'
    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Zeta Concierge  <concierge@askzeta.com>',
      subject: 'Important: Your Zeta Account needs attention'
    )
  end

  def charge_off(user:, possible_close_date:)
    @user = user
    @possible_close_date =
      if possible_close_date.is_a?(String)
        DateTime.parse(possible_close_date)
      else
        possible_close_date
      end
    headers['X-MC-Tags'] = 'charge-off'
    log_email(__callee__.to_s)

    mail(
      to: user.email,
      from: 'Zeta Concierge  <concierge@askzeta.com>',
      subject: 'Your account balance is below $0'
    )
  end

  def interest_rate_change(user:, new_rate:, effective_date:)
    @user = user
    @new_rate = format('%.2f', new_rate.to_f.floor(2))
    @effective_date = effective_date
    @referral_url = user.referral_share_link

    headers['X-MC-Tags'] = 'interest-rate-change'
    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "You can now earn up to #{new_rate}% on your Zeta Account!"
    )
  end

  def interest_rate_decrease(user:,
                             effective_date:,
                             old_apy_string: '2.45',
                             new_apy_string: '2.20')
    @user = user
    @old_apy_string = old_apy_string
    @new_apy_string = new_apy_string
    @effective_date = effective_date
    @referral_url = user.referral_share_link

    headers['X-MC-Tags'] = 'interest-rate-change'
    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Interest Rate Change for Your Account'
    )
  end

  def june_2022_attestation(user:)
    @user = user

    @effective_date = 'July 21st 2022'

    headers['X-MC-Tags'] = 'june_2022_attestation'
    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Team Zeta <concierge@askzeta.com>',
      subject: "Updates to our legal agreements effective #{@effective_date}."
    )
  end

  def vip_enabled(user:, account:)
    @user = user
    @account = account
    headers['X-MC-Tags'] = 'vip_enabled'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user:,
        email: user.email,
        mailer_class: 'AccountMailer',
        mailer: 'vip_enabled'
      )
    end

    mail(
      to: user.email,
      from: 'Team Zeta <concierge@askzeta.com>',
      subject: "You've been upgraded to a Zeta VIP"
    )
  end

  def july_2024_atm_update(user:)
    @user = user

    headers['X-MC-Tags'] = 'july_2024_atm_update'
    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Team Zeta <concierge@askzeta.com>',
      subject: 'Changes to our ATM network effective July 31, 2024'
    )
  end

  def august_2024_mastercard_abu_update(user:)
    @user = user

    headers['X-MC-Tags'] = 'august_2024_mastercard_abu_update'
    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Team Zeta <concierge@askzeta.com>',
      subject: 'Zeta - Mastercard® Automatic Billing Updater'
    )
  end
end
