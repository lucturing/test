require 'rails_helper'

RSpec.describe Accounts::InterestChangeNotifierJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.second }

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

  it 'delivers to all users on the account' do
    expect(AccountMailer).to receive(:interest_rate_change).with(
      user: user
    ).and_return double(deliver: true)
    expect(AccountMailer).to receive(:interest_rate_change).with(
      user: partner
    ).and_return double(deliver: true)
    perform
  end

  it 'wont deliver if the account is closed' do
    account.update(closed_at: 1.minutes.ago)
    expect(AccountMailer).to_not receive(:interest_rate_change)
    perform
  end

  it 'wont deliver if the account is ineligible for interest' do
    account.update(interest_eligible: false)
    expect(AccountMailer).to_not receive(:interest_rate_change)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
