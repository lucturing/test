require 'rails_helper'

RSpec.describe AccountMailer, type: :mailer do
  describe '#monthly_statement' do
    let(:account) { create :account }
    let(:user) { account.primary_user }
    let(:date) { Time.zone.today }
    let(:body) { Nokogiri.HTML(subject.body.encoded) }
    let(:paragraphs) do
      body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
    end

    subject { described_class.monthly_statement(user: user, date: date) }

    it 'renders the headers' do
      expect(subject.subject).to eq(
        "#{date.strftime('%B')} Monthly Statement for your Zeta account"
      )
      expect(subject.to).to eq([user.email])
      expect(subject.from).to eq(['support@askzeta.com'])
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
        It's time for your money date. You can find all the transactions for Team #{account.team.name} on your monthly statement.
        If you ever want to access these statements, you can find them in the Zeta app under Zeta HQ > General Settings > Account Statements.
        Cheers,Zeta Concierge
      BODY

      expect(paragraphs).to eq expected
    end
  end
end
