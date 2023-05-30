# NO PAYCHECK because we didn’t detect a paycheck. We’ll try again on {mmm, dd}.
# PAYCHECK < EXPECTED because your paycheck was less than expected. Click below to update your automation.
# OVER ACH LIMIT You are over your ACH transfer limit. Message your Concierge for more info.
# ELSE  because there was an error, log in to the app and message your concierge for more info.

require 'rails_helper'

RSpec.describe AutomationPlusMailer, type: :mailer do
  describe '#payday_automation_failed' do
    let(:account) { create :account }
    let(:user) { account.primary_user }
    let(:date) { Date.parse('2021-05-24') }
    let(:body) { Nokogiri.HTML(subject.body.encoded) }
    let(:paragraphs) do
      body.search('p').to_a.map(&:text).map(&:strip).join("\n")
    end
    let(:paycheck) do
      create(
        :paycheck,
        account: account,
        name: 'Margie Moo',
        recurring_item_stream:
          create(:recurring_item_stream, merchant_name: 'Gusto')
      )
    end
    let(:payday_instance) do
      create(
        :payday_instance,
        process_on: date,
        disbursements: [
          {
            to_id: create(:account).id,
            to_type: 'Account',
            amount_in_cents: 1250_00
          }
        ],
        paycheck_rule: create(:paycheck_rule, paycheck: paycheck),
        paycheck: paycheck
      )
    end

    subject do
      described_class.payday_automation_failed(
        user: user,
        payday_instance: payday_instance
      )
    end

    it 'renders the headers' do
      expect(subject.subject).to eq('Your Margie Moo automation failed')
      expect(subject.to).to eq([user.email])
      expect(subject.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
      Hi #{user.first_name},
      Your May 24th Margie Moo automation didn't process because we didn't detect a $1,250.00 Gusto paycheck. We'll keep trying to process your automation for two more days.
      Need help or have questions? Reply to this email or message your Concierge in-app.
      Cheers,
      Zeta Concierge
      BODY

      expect(paragraphs).to eq expected
    end

    it 'renders the cta' do
      expect(
        body.search('a').find { |a| a.inner_text.strip == 'View Automation' }[
          'href'
        ]
      ).to end_with("payday?id=#{payday_instance.id}")
    end
  end
end
