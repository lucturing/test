class PaysomeoneMailer < ApplicationMailer
  def digest(digest:)
    @digest = digest
    @user = digest.user
    @cta_url = move_money_url
    @payments = digest.payments
    @active_referral_slug =
      digest.user.referral_links.where(deactivated_at: nil).last.slug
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
      to: @user.delivery_email,
      from: 'Zeta Concierge <no-reply@askzeta.com>',
      subject: subject
    )
  end
end
