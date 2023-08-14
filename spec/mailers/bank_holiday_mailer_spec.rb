require 'rails_helper'

RSpec.describe BankHolidayMailer, type: :mailer do
  describe '#bank_holiday' do
    let(:user) { create :user }
    let(:holiday) { Date.parse('20-02-2023') }
    let(:today) { holiday - 4.days }
    let(:mail) { described_class.bank_holiday(user, date: holiday) }

    it 'renders the headers' do
      expect(mail.subject).to eq('Monday is a bank holiday')
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      body = Nokogiri.HTML(mail.body.encoded)
      paragraphs = body.search('#body-content p').to_a.join("\n")

      expect(paragraphs).to eq <<~BODY.chomp
        As a reminder, this coming Monday, February 20th, is a federal bank holiday. Deposits to and from your Zeta account may be delayed by up to one business day. If possible, please plan accordingly.
        Need help or have questions? Reply to this email or message your Concierge in-app.
        Cheers,
        Team Zeta
      BODY
    end
  end
end
