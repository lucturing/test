class DocumentationRequestMailer < ApplicationMailer
  def application_manual_review(user:, doc_req:, reminder: false)
    @user = user
    @doc_req = doc_req
    @account_type =
      if doc_req.source&.account_applications&.last&.joint?
        'Joint'
      elsif doc_req.source&.account_applications&.last&.individual?
        'Personal'
      else
        ''
      end
    @additional = doc_req.source&.account_applications&.last&.additional?
    @existing_account =
      doc_req.source&.account_applications&.last&.result_account
    @reminder = reminder
    bcc = ENV['SERVER_ENV'] == 'production' ? 'concierge@askzeta.com' : nil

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

    subject = 'Zeta Application Review - Documentation Needed'

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      bcc: bcc,
      subject: subject
    )
  end

  def companion_manual_review(user:, doc_req:, reminder: false)
    @user = user
    @doc_req = doc_req
    @account_type =
      if doc_req.source&.account_applications&.last&.joint?
        'Joint'
      elsif doc_req.source&.account_applications&.last&.individual?
        'Personal'
      else
        ''
      end
    @additional = doc_req.source&.account_applications&.last&.additional?
    @existing_account =
      doc_req.source&.account_applications&.last&.result_account
    @reminder = reminder
    bcc = ENV['SERVER_ENV'] == 'production' ? 'concierge@askzeta.com' : nil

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

    subject = 'Zeta Application Review - Documentation Needed'

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      bcc: bcc,
      subject: subject
    )
  end

  def partner_manual_review(user:, account_application:, partner: nil)
    @user = user
    partners_needing_docs =
      account_application
        .person_applications
        .select { |pa| pa.user_id != user.id }
        .map(&:user)
    @partner_name =
      if partner
        partner&.first_name
      elsif partners_needing_docs.present?
        partners_needing_docs.map(&:first_name).to_sentence
      elsif user.onboarding_partner
        user.onboarding_partner.first_name
      else
        'your partner'
      end
    @account_type = account_application.joint? ? 'Joint' : ''

    headers['X-MC-Tags'] = 'partner-manual-review'

    log_email(__callee__.to_s)
    subject = 'Zeta Application Review - Documentation Needed'
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def manually_sent_reminder(user:, doc_req:)
    @user = user
    @doc_req = doc_req
    @partner_name = user.onboarding_partner&.first_name || 'your partner'
    log_email(__callee__.to_s)
    headers['X-MC-Tags'] = 'MANUAL-documentation-request-reminder'
    subject = '🚨 Action Required: Account Status Pending'

    mail(
      to: user.email,
      from: 'Team Zeta <concierge@askzeta.com>',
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
      to: user.email,
      from: 'Team Zeta <concierge@askzeta.com>',
      subject: subject
    )
  end
end
