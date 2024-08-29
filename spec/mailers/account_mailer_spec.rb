require 'rails_helper'

RSpec.describe AccountMailer, type: :mailer do
  let(:body) { Nokogiri.HTML(subject.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end
  describe '#unfunded_account_closure_warning' do
    let(:user) { create :user, :with_account }

    subject do
      described_class.unfunded_account_closure_warning(user:,
                                                       account: user.accounts.first)
    end

    it 'renders the headers' do
      expect(subject.subject).to eq("We're closing your account")
      expect(subject.to).to eq([user.email])
      expect(subject.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the body' do
      expected = <<~BODY.chomp
          Thanks for your interest in Zeta. Since you have not funded your account, we are moving forward with closing your account on #{
          (Date.current + 7.days).strftime('%B %-d, %Y')
        }. If you'd like to keep using Zeta, you can fund your account before this date.
          Please let us know if you have questions.
          Cheers,Your Zeta Concierge
      BODY

      expect(paragraphs).to eq expected
    end

    it 'renders the title' do
      expect(body.search('#body-content h1').text).to eq(
        'Your account has been scheduled to close'
      )
    end

    it 'renders the CTA' do
      expect(body).to contain_link(path: '/overview', title: 'Fund my account')
    end
  end

  describe '#monthly_statement' do
    let(:account) { create :account }
    let(:user) { account.primary_user }
    let(:date) { Time.zone.today }

    subject { described_class.monthly_statement(user:, date:) }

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
