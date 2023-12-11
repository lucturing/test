class PaysomeoneMailer < ApplicationMailer
  # @todo - move to transfers
  def digest(digest:)
    @digest = digest
    @user = digest.user
    @cta_url = move_money_url
    @payments = digest.payments
    @referral_url = digest.user.referral_share_link
    @mailer =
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
    return if count.zero?
    subject =
      "Your #{'payment'.pluralize(count)} #{'is'.pluralize(count)} on the way"

    mail(
      to: @user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end
end
