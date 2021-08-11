class PaysomeoneMailer < ApplicationMailer
  def digest(digest:)
    @digest = digest
    @user = digest.user
    @cta_url = transfers_url

    if @user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: self.class.name,
        mailer: 'digest'
      )
    end
    headers['X-MC-Tags'] = 'paysomeone-digest'
    count = digest.payments.length
    subject = <<~SUBJECT
      Your #{'payment'.pluralize(count)} #{'is'.pluralize(count)} on the way
    SUBJECT

    mail(
      to: @user.delivery_email,
      from: 'Zeta Concierge <no-reply@askzeta.com>',
      subject: subject
    )
  end
end
