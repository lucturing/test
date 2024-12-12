class IncomingAchDataMailer < ApplicationMailer
  include RouteHelper
  include ApplicationHelper

  def failed(user:, iad:)
    @user = user
    @iad = iad
    @referral_url = user.referral_share_link
    headers['X-MC-Tags'] = 'incoming-ach-data-failed'
    log_email(__callee__.to_s)

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "Your ACH transaction to #{iad.company_name} failed"
    )
  end
end
