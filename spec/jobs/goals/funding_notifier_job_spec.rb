require 'rails_helper'

RSpec.describe Goals::FundingNotifierJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:goal) do
    create(
      :goal,
      account: account, user_ids: account.user_ids, creator: account.users.first
    )
  end
  let(:perform) { described_class.new.perform(id: goal.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'processes the funding notifier' do
    fn = Goals::FundingNotifier.new(goal: goal)
    expect(fn).to receive(:process)
    expect(Goals::FundingNotifier).to receive(:new).with(
      goal: goal
    ).and_return fn
    perform
  end

  it 'safely returns if theres no goal found' do
    expect(Goals::FundingNotifier).to_not receive(:new)
    described_class.new.perform(id: 1234)
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
