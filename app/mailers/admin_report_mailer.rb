class AdminReportMailer < ApplicationMailer
  def user_csv_report(report:)
    @requester = report.requester
    @url = report.secure_url
    headers['X-MC-Tags'] = 'user-csv-report'
    mail(
      to: @requester.email,
      cc: report.notify_eng? ? 'engineering@askzeta.com' : nil,
      from: 'Jarvis <support@askzeta.com>',
      subject: "#{report.name.humanize} is ready to download"
    )
  end
end
