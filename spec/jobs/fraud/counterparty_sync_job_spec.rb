require 'rails_helper'

RSpec.describe Fraud::CounterpartySyncJob, type: :job do
  include ActiveJob::TestHelper

  let(:cp) { create :counterparty, :plaid }
  let(:perform) { described_class.new.perform(id: cp.id) }
  let(:sync_double) do
    instance_double('Fraud::CounterpartySync', process: true)
  end

  it 'enqueues the job' do
    expect { described_class.perform_later(id: cp.id) }.to have_enqueued_job(
        described_class
      )
      .with(id: cp.id)
      .on_queue(:low)
  end

  context 'when no ID is provided' do
    it 'enqueues pending' do
      expect(Fraud::CounterpartySync).to receive(:enqueue_pending)
      described_class.new.perform
    end
  end

  context 'syncable', :include_vault_client, :mock_plaid do
    it 'submits counterparty info' do
      expect(Fraud::CounterpartySync).to receive(:new)
        .with(counterparty: cp, full_sync: true)
        .and_return(sync_double)

      perform
    end

    # context 'plaid error' do
    #   before do
    #     allow(Fraud::CounterpartySync).to receive(:new).and_return(sync_double)
    #     allow(sync_double).to receive(:process).and_raise(
    #       ::Plaid::ApiError.new(
    #         'ITEM_ERROR',
    #         mocked_plaid_product_status,
    #         'this is an error message from plaid',
    #         'lol this is a display message why is everything required',
    #         'request_id'
    #       )
    #     )
    #   end

    #   context 'not ready' do
    #     let(:mocked_plaid_product_status) { 'PRODUCT_NOT_READY' }

    #     it 'raises a safe retry error' do
    #       expect { perform }.to raise_error(SafeJobRetryError)
    #     end
    #   end

    #   context 'unlinked' do
    #     let(:mocked_plaid_product_status) { 'ITEM_LOGIN_REQUIRED' }

    #     it 'sets unlinked' do
    #       expect { perform }.to change { cp.reload.linked? }
    #         .from(true)
    #         .to(false)
    #     end
    #   end
    # end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
