# NO PAYCHECK because we didn’t detect a paycheck. We’ll try again on {mmm, dd}.
# PAYCHECK < EXPECTED because your paycheck was less than expected. Click below to update your automation.
# OVER ACH LIMIT You are over your ACH transfer limit. Message your Concierge for more info.
# ELSE  because there was an error, log in to the app and message your concierge for more info.

require 'rails_helper'

RSpec.describe AutomationPlusMailer, type: :mailer do
  let(:body) { Nokogiri.HTML(subject.body.encoded) }
  let(:paragraphs) { body.search('p').to_a.map(&:text).map(&:strip).join("\n") }
  let(:account) { create :account }
  let(:user) { account.primary_user }
  let(:date) { Date.parse('2021-05-24') }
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

  describe '#payday_automation_failed' do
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

  describe '#payday_automation_delayed' do
    subject do
      described_class.payday_automation_delayed(
        user: user,
        payday_instance: payday_instance
      )
    end

    it 'renders the headers' do
      expect(subject.subject).to eq('Update about your Margie Moo automation')
      expect(subject.to).to eq([user.email])
      expect(subject.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
      Hi #{user.first_name},
      Your Margie Moo automation for May 24th didn't process because we didn't detect a $1,250.00 Gusto paycheck. We'll keep trying to process your automation for two more days.
      Your paycheck may be delayed because
      Your original payday fell on a federal holiday.
      Your original payday fell on a weekend.
      There was an issue processing your payroll through your payroll provider.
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

  describe '#payday_automation_succeeded' do
    subject do
      described_class.payday_automation_succeeded(
        user: user,
        payday_instance: payday_instance,
        disbursements: [
          OpenStruct.new(
            amount_in_cents: 10_00,
            to: Account.last,
            to_type: 'Account',
            transfer: OpenStruct.new(id: 'transfer_id', status: 'pending'),
            name: 'Another Account',
            icon_url: 'abc.png'
          )
        ]
      )
    end

    it 'renders the headers' do
      expect(subject.subject).to eq('Your Margie Moo automation is on its way')
      expect(subject.to).to eq([user.email])
      expect(subject.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
      Hi #{user.first_name},
      We detected your paycheck and are processing your Margie Moo automation. Here are the details below:
      Paycheck
      Margie Moo
      +$10,000.00
      Bills
      No bills selected
      Goals
      No goals selected
      Linked accounts
      Another Account
      $10.00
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
