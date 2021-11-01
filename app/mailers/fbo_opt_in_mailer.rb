class FboOptInMailer < ApplicationMailer
  def announcement(user:)
    @user = user
    @cta_url =
      "https://#{
        ENV['SERVER_ENV'] == 'production' ? 'card' : 'card-preprod'
      }.askzeta.com/opt-in-reminder"
    @cutoff_date = Date.parse('2021-09-24')
    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'announcement'
      )
    end
    headers['X-MC-Tags'] = 'fbo_announcement'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      subject: 'Opt-in today for access'
    )
  end

  def account_open(user:)
    @user = user
    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'account_open'
      )
    end
    headers['X-MC-Tags'] = 'fbo_card_issued'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your new Zeta account and Limited Edition cards'
    )
  end

  def card_activation_reminder(user:)
    @user = user
    @cutoff_date = Date.parse('2021-09-24')
    @cta_url = overview_url
    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'card_activation_reminder'
      )
    end
    headers['X-MC-Tags'] = 'fbo_card_activation_reminder'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Activate your new Zeta Limited Edition cards!'
    )
  end

  def direct_deposit_reminder(user:)
    @user = user
    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'direct_deposit_reminder'
      )
    end
    headers['X-MC-Tags'] = 'fbo_direct_deposit_reminder'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Zeta Direct Deposit'
    )
  end

  def whats_next(user:)
    @user = user
    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'whats_next'
      )
    end
    headers['X-MC-Tags'] = 'fbo_whats_next'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Thank you for opting in!'
    )
  end

  def reminder(user:)
    @user = user
    @cta_url =
      "https://#{
        ENV['SERVER_ENV'] == 'production' ? 'card' : 'card-preprod'
      }.askzeta.com/opt-in-reminder"

    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'reminder'
      )
    end
    headers['X-MC-Tags'] = 'fbo_reminder'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      subject: "Don't forget: Action Required"
    )
  end

  def reminder2(user:)
    @user = user
    @cta_url =
      "https://#{
        ENV['SERVER_ENV'] == 'production' ? 'card' : 'card-preprod'
      }.askzeta.com/opt-in-reminder"
    @cutoff_date = Date.parse('2021-09-24')

    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'reminder2'
      )
    end
    headers['X-MC-Tags'] = 'fbo_reminder2'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Account Action Required'
    )
  end

  def upgrade_checklist(user:, account:, team_name:)
    @user = user
    @account = account
    @team_name = team_name
    @cutoff_date = Date.parse('2021-09-24')
    @dirdep_names = account.trans.direct_deposit.distinct(:name).pluck(:name)
    @service_names = []
    [
      'Paypal',
      'Venmo',
      'Zelle',
      'Cash App',
      'Cashapp',
      'Square Cash'
    ].map do |n|
      if account
           .trans
           .not_hold
           .real
           .debit
           .where('name ilike ?', "%#{n.downcase}%")
           .exists?
        @service_names << n
      end
    end

    @vendors =
      Transactions::RecurringIdentifier
        .new(user: user, account: account)
        .possible_bills
        .map(&:name)

    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'upgrade_checklist'
      )
    end
    headers['X-MC-Tags'] = 'fbo_upgrade_checklist'
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <no-reply@askzeta.com>',
      subject: 'Zeta Joint Cards Upgrade Checklist'
    )
  end

  def last_chance_notice(user:)
    @user = user
    @cta_url =
      "https://#{
        ENV['SERVER_ENV'] == 'production' ? 'card' : 'card-preprod'
      }.askzeta.com/opt-in-reminder"

    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'last_chance'
      )
    end
    headers['X-MC-Tags'] = 'fbo_last_chance_notice'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Last Chance Notice: Account Opt In Required'
    )
  end

  def account_closure_non_opted_in(user:)
    @user = user
    if user.persisted? && user.is_a?(User)
      if EmailLog.where(user: user, mailer: 'account_closure_non_opted_in')
           .exists?
        return
      end
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'account_closure_non_opted_in'
      )
    end
    headers['X-MC-Tags'] = "fbo_#{__callee__}"
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      subject:
        'Opt in before your Zeta Joint Cards account closes on 10/31/2021'
    )
  end

  def account_closure_opted_in_not_migrated(user:)
    @user = user

    if user.persisted? && user.is_a?(User)
      if EmailLog.where(
           user: user,
           mailer: 'account_closure_opted_in_not_migrated'
         ).exists?
        return
      end
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'account_closure_opted_in_not_migrated'
      )
    end
    headers['X-MC-Tags'] = "fbo_#{__callee__}"
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      subject: 'Your Old Zeta Joint Cards account will close on 10/31/2021'
    )
  end

  def account_closure_migration_complete(user:)
    @user = user

    if user.persisted? && user.is_a?(User)
      if EmailLog.where(
           user: user,
           mailer: 'account_closure_migration_complete'
         ).exists?
        return
      end
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'account_closure_migration_complete'
      )
    end
    headers['X-MC-Tags'] = "fbo_#{__callee__}"
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      subject: 'Your Old Zeta Joint Cards account will close on 10/31/2021'
    )
  end

  def account_closed(close_type:, user:, closed_account:, fbo_account:)
    @close_type = close_type
    @user = user
    @closed_account = closed_account
    @fbo_account = fbo_account

    if user.persisted? && user.is_a?(User)
      if EmailLog.where(user: user, mailer: 'fbo_migration_account_closed')
           .exists?
        return
      end
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'fbo_migration_account_closed'
      )
    end

    headers['X-MC-Tags'] = 'fbo_migration_account_closed'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      subject:
        if close_type == 'migrated'
          'Zeta Joint Cards: Account Update'
        else
          'Thank you for trying Zeta Joint Cards'
        end
    )
  end
end
