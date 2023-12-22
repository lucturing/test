class TaxesMailer < ApplicationMailer
  include RouteHelper

  def secure_link(user:)
    @user = user
    @referral_url = user.referral_share_link
    @url = april_filing_url(user: user)

    headers['X-MC-Tags'] = 'april-secure-web-link'
    log_email(__callee__.to_s)

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "Here's your secure link to tax filing with April"
    )
  end
end
