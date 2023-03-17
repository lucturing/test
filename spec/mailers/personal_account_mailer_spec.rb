require 'rails_helper'

RSpec.describe PersonalAccountMailer, type: :mailer do
  describe '#rejected' do
    let(:user) { create :user }
    let(:mail) { described_class.rejected(user: user) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Your Personal Zeta Account Application')
      expect(mail.to).to eq([user.delivery_email])
      expect(mail.from).to eq(['hello@askzeta.com'])
    end

    it 'renders the copy' do
      body = Nokogiri.HTML(mail.body.encoded)
      paragraphs = body.search('p').to_a.join("\n")

      expect(paragraphs).to eq <<~BODY.chomp
        Hi #{user.first_name},
        Thanks a ton for your interest in Zeta!
        Unfortunately, we could not open your Zeta Personal Account.
        If you think we might have made a mistake, feel free to send us an email. Otherwise, we hope our paths cross again in the future.
        With regrets,
        Team Zeta
        PLEASE DO NOT REPLY TO THIS EMAIL WITH YOUR PRIVATE INFORMATION.
      BODY
    end
  end
end
