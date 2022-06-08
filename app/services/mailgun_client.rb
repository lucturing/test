class MailgunClient
  def send(
    from: 'support@cx.askzeta.com',
    to:,
    subject:,
    content:,
    attachments: [],
    message_id: nil
  )
    mb = Mailgun::MessageBuilder.new
    mb.from(from)
    mb.add_recipient(:to, to)
    if ENV['SERVER_ENV'] == 'production'
      mb.add_recipient(:cc, 'secure-support@cx.askzeta.com')
    end
    mb.subject(subject)
    mb.body_text(content)
    mb.body_html("<html><body>#{content.gsub("\n", '<br />')}</body></html>")
    mb.message_id(message_id) if message_id

    attachments.map { |att| mb.add_attachment(att.tempfile, att.file_name) }

    client.send_message ENV['CX_MAIL_DOMAIN'], mb
  end

  def client
    @client ||= Mailgun::Client.new(ENV['CX_MAILGUN_KEY'])
  end
end
