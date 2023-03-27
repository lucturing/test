class AccountMailer < ApplicationMailer
  include RouteHelper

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

  def tax_1099(user:)
    @user = user
    @cta_url = statements_url
    mail(
      to: user.delivery_email,
      from: 'Zeta VIP <vip@askzeta.com>',
      subject: 'Updated 1099-INT form is available'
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
          date.strftime('%B')
        } Monthly Statement for your Zeta #{'account'.pluralize(user.active_teams.with_open_accounts.count)}"
    )
  end

  def close_account(user:, account:)
    @user = user
    @account = account
    @team_name = account.team.name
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
      subject: 'Are you still interested in you Zeta Account?'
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
      subject: 'Your Zeta Account Requires Attention'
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
      subject: 'Your Zeta Account Requires Attention'
    )
  end

  def overdrawn_reminder(user:, account:)
    @user = user
    @account = account
    headers['X-MC-Tags'] = 'overdrawn-reminder'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'overdrawn_reminder'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge  <concierge@askzeta.com>',
      subject: 'Your account balance is below $0'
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
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'charge_off'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge  <vip@askzeta.com>',
      subject: 'Your account balance is below $0'
    )
  end

  def interest_rate_change(user:)
    @user = user
    @cta_url = overview_url

    headers['X-MC-Tags'] = 'interest-rate-change'
    if user.is_a?(User) && user&.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'AccountMailer',
        mailer: 'interest_rate_change'
      )
    end
    mail(
      to: user.email,
      from: 'Team Zeta <support@askzeta.com>',
      subject: 'You can now earn up to 2.43% on your Zeta Account!'
    )
  end

  def june_2022_attestation(user:)
    @user = user

    @effective_date = 'July 21st 2022'

    headers['X-MC-Tags'] = 'june_2022_attestation'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'AccountMailer',
      mailer: 'june_2022_attestation'
    )
    mail(
      to: user.delivery_email,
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
        user: user,
        email: user.email,
        mailer_class: 'AccountMailer',
        mailer: 'vip_enabled'
      )
    end

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <concierge@askzeta.com>',
      subject: "You've been upgraded to a Zeta VIP"
    )
  end
end
