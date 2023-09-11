class UserReportMailer < ApplicationMailer
  # @todo - move to AccountMailer
  def user_tx_download(report:, account:)
    @report = report
    @account = account
    headers['X-MC-Tags'] = 'user-tx-download'
    mail(
      to: @report.requester.email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject:
        "#{report.start_date.strftime('%b %d, %Y')} to #{report.end_date.strftime('%b %d, %Y')} Transaction History"
    )
  end
end
