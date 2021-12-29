class DocumentationRequestMailer < ApplicationMailer
  def application_manual_review(user:, doc_req:, reminder: false)
    @user = user
    @doc_req = doc_req
    @reminder = reminder
    bcc = ENV['SERVER_ENV'] == 'production' ? 'vip@askzeta.com' : nil

    # todo - modify title if reminder is present

    headers['X-MC-Tags'] = 'documentation-request'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    subject =
      if reminder
        'REMINDER COPY'
      else
        'Zeta Joint Cards Application Review - Documentation Needed'
      end

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <vip@askzeta.com>',
      bcc: bcc,
      subject: subject
    )
  end
end
