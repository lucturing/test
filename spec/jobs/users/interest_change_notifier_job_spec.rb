require 'rails_helper'

RSpec.describe Users::InterestChangeNotifierJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.second }

  let(:perform) do
    described_class.new.perform(
      id: user.id,
      new_rate: 0.01,
      effective_date: Date.today
    )
  end

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'delivers to all users on the account' do
    expect(AccountMailer).to receive(:interest_rate_change).with(
      user: user,
      new_rate: 0.01,
      effective_date: Date.today
    ).and_return double(deliver: true)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
