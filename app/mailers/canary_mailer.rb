class AdminReportMailer < ApplicationMailer
  NOTIFY_EMAIL = 'engineering@askzeta.com'
  ESCALATE_EMAIL = 'engineering-alerts@askzeta.com'

  def notify(subject: 'An issue needs attention', message:)
    @message = message
    mail(
      to: NOTIFY_EMAIL, from: 'JC Canary <canary@askzeta.com>', subject: subject
    )
  end

  def escalate(subject: '[IMPORTANT] An issue needs attention now', message:)
    @message = message
    mail(
      to: ESCALATE_EMAIL,
      from: 'JC Canary <canary@askzeta.com',
      subject: subject
    )
  end
end
