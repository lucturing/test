class CanaryMailer < ApplicationMailer
  NOTIFY_EMAIL = 'engineering@askzeta.com'
  ESCALATE_EMAIL = 'engineering-alerts@askzeta.com'

  def notify(
    subject: 'An issue needs attention',
    message:,
    recipient: NOTIFY_EMAIL
  )
    to =
      if ENV['SERVER_ENV'] == 'production'
        NOTIFY_EMAIL
      else
        "test+canary+#{ENV['SERVER_ENV'].downcase}@askzeta.com"
      end
    @message = message
    mail(to: to, from: 'JC Canary <canary@askzeta.com>', subject: subject)
      .deliver
  end

  def escalate(subject: '[IMPORTANT] An issue needs attention now', message:)
    to =
      if ENV['SERVER_ENV'] == 'production'
        ESCALATE_EMAIL
      else
        "test+canary+#{ENV['SERVER_ENV'].downcase}@askzeta.com"
      end
    @message = message
    mail(to: to, from: 'JC Canary <canary@askzeta.com', subject: subject)
      .deliver
  end
end
