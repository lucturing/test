class AdminReportMailer < ApplicationMailer
  def report_ready(report:)
    @requester = report.requester
    @url = report.secure_url
    headers['X-MC-Tags'] = 'admin-report-ready'
    mail(
      to: @requester.email,
      cc: report.notify_eng? ? 'engineering@askzeta.com' : nil,
      from: 'Jarvis <support@askzeta.com>',
      subject: "#{report.name.humanize} is ready to download"
    )
  end
end
