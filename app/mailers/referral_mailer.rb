class ReferralMailer < ApplicationMailer
  def converted(recipient:, log:)
    @recipient = recipient
    @log = log
    @referred_users = log.referred_account.users.map(&:first_name).to_sentence

    headers['X-MC-Tags'] = 'referral-converted'
    if recipient.is_a?(User) && recipient.persisted?
      EmailLog.create(
        user: recipient,
        email: recipient.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    subject = 'Zeta Joint Cards Application Review - Documentation Needed'

    mail(
      to: recipient.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end
end
