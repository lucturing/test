require 'rails_helper'

RSpec.describe SubscriptionInvoices::DunningProcessor do
  let(:account) { create :account }
  let(:subscription) do
    create(:subscription, :active, subscriber: account.team.household)
  end
  let(:invoice) { subscription.subscription_invoices.first }
  let(:subject) { described_class.new(invoice: invoice) }
  let!(:features) do
    TeamFeature.create(
      name: TeamFeature::CARDS_PLUS,
      description: 'Cards+ feature set for teams'
    )
    TeamFeature.create(
      name: TeamFeature::PAYCHECK_AUTOMATION,
      description: 'Cards+ feature set for teams'
    )
  end

  before { invoice.update(status: 'billing_error') }

  describe '#process' do
    context 'when the invoice is in the grace period' do
      it 'does nothing and returns false if the invoice is not in billing error' do
        invoice.update(status: 'pending')
        expect(subject.reprocessor).to_not receive(:process)
        expect(subject.process).to eq false
      end

      it 'reprocesses the invoice' do
        expect(subject.reprocessor).to receive(:process)
        expect(subject).to_not receive(:handle_termination)
        expect(subject.process).to eq true
      end
    end

    context 'when the grace period has lapsed', :focus do
      before { invoice.update(date_of_billing: 15.days.ago) }

      it 'handles the termination of the subscription' do
        expect(invoice).to have_attributes(
          billing_cancelation_reason: nil,
          billing_canceled_at: nil,
          status: 'billing_error'
        )
        expect(subject.subscription_canceler).to receive(:process)
          .with(revoke_features_immediately: true)
          .and_call_original
        subject.process

        expect(
          invoice.reload.billing_cancelation_reason
        ).to eq 'exceeded grace period'
        expect(invoice.billing_canceled_at).to be_present
        expect(invoice.status).to eq 'dead'
        expect(
          account
            .reload
            .team
            .enabled_features
            .map(&:name)
            .include?('cards_plus')
        ).to eq false
      end
    end
  end

  describe '#grace_period_exceeded?' do
    it 'returns false if the invoice is not past the grace period' do
      expect(subject.grace_period_exceeded?).to eq false
    end
    it 'returns true if the invoice is past the grace period' do
      invoice.update(date_of_billing: 15.days.ago)
      expect(subject.grace_period_exceeded?).to eq true
    end
  end
end
