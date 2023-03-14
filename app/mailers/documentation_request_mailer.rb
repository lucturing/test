class DocumentationRequestMailer < ApplicationMailer
  def application_manual_review(user:, doc_req:, reminder: false)
    @user = user
    @doc_req = doc_req
    @account_type =
      if doc_req.source&.account_application&.joint?
        ' Joint'
      elsif doc_req.source&.account_application&.individual?
        ' Personal'
      else
        ''
      end
    @reminder = reminder
    bcc = ENV['SERVER_ENV'] == 'production' ? 'vip@askzeta.com' : nil

    headers['X-MC-Tags'] =
      reminder ? 'documentation-request-reminder' : 'documentation-request'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    subject =
      "Zeta#{@account_type} Account Application Review - Documentation Needed"

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      bcc: bcc,
      subject: subject
    )
  end

  def partner_manual_review(user:)
    @user = user
    headers['X-MC-Tags'] = 'partner-manual-review'

    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    subject = 'Zeta Account Application Review - Documentation Needed'

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      subject: subject
    )
  end

  def manually_sent_reminder(user:, doc_req:)
    @user = user
    @doc_req = doc_req
    @partner_name = user.onboarding_partner&.first_name || 'your partner'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end
    headers['X-MC-Tags'] = 'MANUAL-documentation-request-reminder'
    subject = '🚨 Action Required: Account Status Pending'

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      subject: subject
    )
  end

  def manually_sent_partner_reminder(user:)
    @user = user
    @partner_name = user.onboarding_partner&.first_name || 'your partner'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end
    headers['X-MC-Tags'] = 'MANUAL-documentation-request-partner-reminder'
    subject = '🚨 Reminder: Account Status Pending'

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      subject: subject
    )
  end
end
