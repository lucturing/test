require 'rails_helper'

RSpec.describe Transactions::HoldReleaserJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:tx) { create(:tran, account: account) }

  let(:perform) { described_class.new.perform(id: tx.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in the urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'runs the hold releaser for a transaction' do
    expect(Tran).to receive(:find_by).with(id: tx.id).and_return(tx)
    updater = Transactions::HoldReleaser.new(tx: tx)
    expect(updater).to receive(:process)
    expect(Transactions::HoldReleaser).to receive(:new).with(
      tx: tx
    ).and_return updater
    perform
  end

  it 'enqueues all the holds if no specific id is specified' do
    expect(Transactions::HoldReleaser).to receive(:enqueue_hold_releases)
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
