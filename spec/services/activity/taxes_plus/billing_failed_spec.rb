require 'rails_helper'

RSpec.describe Activity::TaxesPlus::BillingFailed do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: Activity::TaxesPlus::BillingFailed::EVENT,
      meta: {
        tax_filing_id: tax_filing.id
      }
    )
  end
  let(:tax_filing) { create(:tax_filing, user: user) }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::TaxesPlus::BillingFailed::EVENT
      ).to eq 'taxes_plus_billing_failed'
    end
  end

  describe '#process' do
    it 'creates a comment for all users on the filing' do
      subject.process
      expect(subject.comment.id).to be_present
      expect(
        subject.comment.body
      ).to eq "Hi there, we were unable to charge your Taxes+ payment on your Zeta account. Are you able to fund your account so we can process this payment?\n\nNot resolving this payment issue within 7 days will results in a voided return."
    end

    it 'escalates to CX' do
      expect(Canary::Escalations::Cx).to receive(:notify).with(
        summary: 'Tax filing billing failed',
        data: {
          filing_id: tax_filing.id,
          user_id: tax_filing.user_id
        }
      )
      subject.process
    end
  end

  describe '#process_async' do
    it 'enqueues a job' do
      expect(Activity::AsyncProcessJob).to receive(:perform_later).with(
        activity_event_id: event.id
      )
      subject.process_async
    end
  end
end
