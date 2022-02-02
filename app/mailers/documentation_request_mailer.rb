class DocumentationRequestMailer < ApplicationMailer
  def application_manual_review(user:, doc_req:, reminder: false)
    @user = user
    @doc_req = doc_req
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

    subject = 'Zeta Joint Cards Application Review - Documentation Needed'

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      bcc: bcc,
      subject: subject
    )
  end

  def partner_manual_review(user:)
    @user = user
    bcc = ENV['SERVER_ENV'] == 'production' ? 'vip@askzeta.com' : nil

    headers['X-MC-Tags'] = 'partner-manual-review'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    subject = 'Zeta Joint Cards Application Review - Documentation Needed'

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      bcc: bcc,
      subject: subject
    )
  end
end
