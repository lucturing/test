class UserReportMailer < ApplicationMailer
  def user_tx_download(report:)
    @requester = report.requester
    @url = SecureFiles::AdminReportUploader.get_url_for(report.output_url)
    headers['X-MC-Tags'] = 'user-tx-download'
    mail(
      to: @requester.email,
      from: 'Jarvis <support@askzeta.com>',
      subject: "#{report.name.humanize} is ready to download"
    )
  end
end
