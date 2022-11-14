class CanaryMailer < ApplicationMailer
  NOTIFY_EMAIL = 'engineering@askzeta.com'
  ESCALATE_EMAIL = 'engineering-alerts@askzeta.com'

  def notify(subject: 'An issue needs attention', message:, to: nil)
    deliver_to =
      if ENV['SERVER_ENV'] == 'production'
        to || NOTIFY_EMAIL
      else
        to || "test+canary.#{ENV['SERVER_ENV'].downcase}@askzeta.com"
      end
    @message = message

    mail(
      to: deliver_to,
      from: 'JC Canary <canary@askzeta.com>',
      subject: subject
    ).deliver
  end

  def escalate(
    subject: '[IMPORTANT] An issue needs attention now',
    message:,
    to: nil
  )
    deliver_to =
      if ENV['SERVER_ENV'] == 'production'
        to || ESCALATE_EMAIL
      else
        to || "test+canary.#{ENV['SERVER_ENV'].downcase}@askzeta.com"
      end
    @message = message
    mail(
      to: deliver_to,
      from: 'JC Canary <canary@askzeta.com>',
      subject: subject
    ).deliver
  end
end
