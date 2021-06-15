require 'rails_helper'

RSpec.describe Users::OwnerSyncJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:perform) do
    described_class.new.perform(account_id: account.id, user_id: user.id)
  end

  it 'enqueues the job' do
    expect {
      described_class.perform_later(account_id: account.id, user_id: user.id)
    }.to change(ActiveJob::Base.queue_adapter.enqueued_jobs, :size).by(1)
  end

  it 'is in urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'calls the owner sync' do
    sync = Users::OwnerSync.new(account: account, user: user)
    expect(sync).to receive(:process)
    expect(Users::OwnerSync).to receive(:new).with(
      account: account, user: user
    ).and_return sync

    perform
  end

  it 'raises an error if the account cant be found' do
    expect {
      described_class.new.perform(account_id: 1234, user_id: user.id)
    }.to raise_error Exception
  end

  it 'raises an error if the user cant be found for the account' do
    expect {
      described_class.new.perform(
        account_id: account.id, user_id: create(:user).id
      )
    }.to raise_error Exception
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
