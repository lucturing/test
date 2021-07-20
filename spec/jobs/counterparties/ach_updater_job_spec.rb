require 'rails_helper'

RSpec.describe Counterparties::AchUpdaterJob, type: :job do
  include ActiveJob::TestHelper

  let!(:counterparty) do
    create(
      :counterparty,
      creator: create(:user),
      plaid_access_token: '1234',
      linked: true
    )
  end

  before { counterparty.external_keys.destroy_all }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in medium queue' do
    expect(described_class.new.queue_name).to eq('medium')
  end

  context 'without a counterparty id' do
    let(:perform) { described_class.new.perform }

    it 'enqueues a job for eligible counterparties' do
      expect(Counterparty).to receive(:eligible_for_ach_update)
        .and_call_original
      expect(Counterparties::AchUpdaterJob).to receive(:perform_later).with(
        counterparty_id: counterparty.id
      )
      perform
    end
  end

  context 'with a counterparty id' do
    let(:perform) do
      described_class.new.perform(counterparty_id: counterparty.id)
    end

    it 'calls the updater for the counterparty' do
      au = Counterparties::AchUpdater.new(counterparty: counterparty)
      expect(au).to receive(:process)
      expect(Counterparties::AchUpdater).to receive(:new).with(
        counterparty: counterparty
      ).and_return au
      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
