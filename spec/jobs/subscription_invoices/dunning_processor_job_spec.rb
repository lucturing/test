require 'rails_helper'

RSpec.describe SubscriptionInvoices::DunningProcessorJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create :account }
  let!(:subscription) do
    create(:subscription, :active, subscriber: account.team.household)
  end

  it 'is enqueued on the right queue' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue(:low)
  end

  describe '#perform' do
    let(:perform) do
      described_class.new.perform(
        id: subscription.subscription_invoices.first.id
      )
    end

    it 'calls the processor' do
      dp =
        SubscriptionInvoices::DunningProcessor.new(
          invoice: subscription.subscription_invoices.first
        )
      expect(dp).to receive(:process)
      expect(SubscriptionInvoices::DunningProcessor).to receive(:new)
        .with(invoice: subscription.subscription_invoices.first)
        .and_return(dp)
      perform
    end

    it 'enqueues a job for all subscriptions that need dunning' do
      expect(SubscriptionInvoice).to receive(:for_dunning).and_return(
        SubscriptionInvoice.all
      )
      expect(SubscriptionInvoices::DunningProcessorJob).to receive(
        :perform_later
      ).with(id: SubscriptionInvoice.first.id)
      described_class.new.perform
    end
  end
  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
