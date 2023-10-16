class UserReportMailer < ApplicationMailer
  # @todo - move to AccountMailer
  def user_tx_download(report:, account:)
    @report = report
    @account = account
    headers['X-MC-Tags'] = 'user-tx-download'
    @referral_url = @report.requester.referral_share_link
    mail(
      to: @report.requester.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "Here's a list of your transactions"
    )
  end
end
