class AdminReportMailer < ApplicationMailer
  def user_csv_report(report:)
    @requester = report.requester
    @url = SecureFiles::AdminReportUploader.get_url_for(report.output_url)
    headers['X-MC-Tags'] = 'user-csv-report'

    mail(
      to: @requester.email,
      from: 'Jarvis <support@askzeta.com>',
      subject: "#{report.name.humanize} is ready to download"
    )
  end
end
