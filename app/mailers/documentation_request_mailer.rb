class DocumentationRequestMailer < ApplicationMailer
  def application_manual_review(user:, doc_req:)
    @user = user
    @doc_req = doc_req

    headers['X-MC-Tags'] = 'documentation-request'
    if user.is_a?(User) && user.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Zeta Joint Cards Application Review - Documentation Needed'
    )
  end
end
