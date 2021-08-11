require 'rails_helper'

RSpec.describe Transactions::HoldReleaserJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:tx) { create(:tran, account: account) }

  let(:perform) { described_class.new.perform(id: tx.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .at(:no_wait)
      .on_queue('urgent')
  end

  it 'runs the hold releaser for a transaction' do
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
