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
    headers['X-MC-Tags'] = 'fbo_account_open'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your new Zeta account and Limited Edition cards'
    )
  end

  def card_activation_reminder(user:)
    @user = user
    @cutoff_date = Date.parse('2021-09-02')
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
    @cutoff_date = Date.parse('2021-09-02')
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
    @cutoff_date = Date.parse('2021-09-02')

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
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta Joint Card Upgrade'
    )
  end

  def reminder2(user:)
    @user = user
    @cta_url =
      "https://#{
        ENV['SERVER_ENV'] == 'production' ? 'card' : 'card-preprod'
      }.askzeta.com/opt-in-reminder"
    @cutoff_date = Date.parse('2021-09-02')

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
    @cutoff_date = Date.parse('2021-09-02')
    @vendors =
      Transactions::RecurringIdentifier
        .new(user: user, account: account)
        .possible_bills
        .map(&:name)
    @vendors = %w[Amazon Apple Google Netflix] unless @vendors.present?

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
end
