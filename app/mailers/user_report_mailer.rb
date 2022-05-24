class UserReportMailer < ApplicationMailer
  def user_tx_download(report:)
    @report = report
    headers['X-MC-Tags'] = 'user-tx-download'
    mail(
      to: @requester.email,
      from: 'Jarvis <support@askzeta.com>',
      subject: "#{report.name.humanize} is ready to download"
    )
  end
end
