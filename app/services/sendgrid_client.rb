require 'sendgrid-ruby'

class SendgridClient
  def send(from: 'support@cx.askzeta.com', to:, subject:, content:)
    client.mail._('send').post(
      request_body:
        SendGrid::Mail.new(
          SendGrid::Email.new(email: from),
          subject,
          SendGrid::Email.new(email: to),
          SendGrid::Content.new(type: 'text/plain', value: content)
        ).to_json
    )
  end

  def client
    @client ||= SendGrid::API.new(api_key: ENV['SENDGRID_API_KEY']).client
  end
end
