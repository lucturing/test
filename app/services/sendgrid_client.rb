require 'sendgrid-ruby'

class SendgridClient
  def send(
    from: 'support@cx.askzeta.com', to:, subject:, content:, attachments: []
  )
    mail = SendGrid::Mail.new
    mail.from = SendGrid::Email.new(email: from)
    mail.subject = subject
    mail.add_content(SendGrid::Content.new(type: 'text/plain', value: content))

    personalization = SendGrid::Personalization.new
    personalization.add_to(SendGrid::Email.new(email: to))
    mail.add_personalization(personalization)

    attachments.map do |att|
      attachment = SendGrid::Attachment.new
      attachment.content = Base64.strict_encode64(att.file_contents)
      attachment.disposition = 'attachment'
      attachment.content_id = att.file_name.split('.').first
      attachment.filename = att.file_name
      attachment.type = att.content_type

      mail.add_attachment(attachment)
    end

    client.mail._('send').post(request_body: mail.to_json)
  end

  def client
    @client ||= SendGrid::API.new(api_key: ENV['SENDGRID_API_KEY']).client
  end
end
