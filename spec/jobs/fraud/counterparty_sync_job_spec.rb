require 'rails_helper'

RSpec.describe Fraud::CounterpartySyncJob, type: :job do
  include ActiveJob::TestHelper

  let(:cp) { create :counterparty, :plaid }
  let(:perform) { described_class.new.perform(id: cp.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later(id: cp.id) }.to have_enqueued_job(
        described_class
      )
      .with(id: cp.id)
      .on_queue(:low)
  end

  context 'syncable', :mock_plaid do
    it 'submits counterparty info' do
      expect(Fraud::CounterpartySync).to receive(:new)
        .with(counterparty: cp, full_sync: true)
        .and_return(double(process: true))

      perform
    end

    context 'not ready' do
      let(:mocked_plaid_product_status) { 'not_ready' }

      it 'raises a safe retry error' do
        expect { perform }.to raise_error(SafeJobRetryError)
      end
    end

    context 'not ready' do
      let(:mocked_plaid_product_status) { 'not_ready' }

      it 'raises a safe retry error' do
        expect { perform }.to raise_error(SafeJobRetryError)
      end
    end

    context 'unlinked' do
      let(:mocked_plaid_product_status) { 'login_required' }

      it 'sets unlinked' do
        expect { perform }.to change { cp.reload.linked? }.from(true).to(false)
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
