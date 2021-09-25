require 'rails_helper'

RSpec.describe Accounts::RiskUpdaterJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }

  let(:perform) { described_class.new.perform(id: account.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'updates a single account if provided an id' do
    expect(Account).to receive(:find_by)
      .with(id: account.id)
      .and_return(account)
    updater = Accounts::RiskUpdater.new(account: account)
    expect(updater).to receive(:process)
    expect(Accounts::RiskUpdater).to receive(:new).with(
      account: account
    ).and_return updater
    perform
  end

  it 'triggers the enqueuer if no account id is specified' do
    expect(Accounts::RiskUpdater).to receive(:enqueue)
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
