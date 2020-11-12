require 'rails_helper'

RSpec.describe CheckDeposits::StatusCheckerJob, type: :job do
  include ActiveJob::TestHelper
  let(:deposit) { build(:check_deposit) }

  let(:perform) { described_class.new.perform(id: 123) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'updates a single deposit if provided an id' do
    expect(CheckDeposit).to receive(:find_by).with(id: 123).and_return(deposit)
    updater = CheckDeposits::Updater.new(check_deposit: deposit)
    expect(updater).to receive(:process)
    expect(CheckDeposits::Updater).to receive(:new).with(
      check_deposit: deposit
    ).and_return updater
    perform
  end

  it 'safely fails if the deposit doesnt exist' do
    expect_any_instance_of(CheckDeposits::Updater).to_not receive(:process)
    expect { described_class.new.perform(id: 1234) }.to_not raise_error
  end

  it 'triggers the enqueuer if no id is specified' do
    expect(CheckDeposit).to receive(:enqueue_status_updates)
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
