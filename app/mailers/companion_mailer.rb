class CompanionMailer < ApplicationMailer
  def companion_added(user:, account_id:, companion:)
    @user = user
    @companion = companion
    @account = Account.find(account_id)
    @cta_url = manage_account_url(account_id)
    @referral_url = user.referral_share_link

    headers['X-MC-Tags'] = 'companion-added'

    log_email(__callee__.to_s)
    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'New Companion added to your Zeta Account'
    )
  end
end
