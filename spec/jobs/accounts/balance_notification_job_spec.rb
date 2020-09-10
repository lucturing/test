require 'rails_helper'

RSpec.describe Accounts::BalanceNotificationJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { create(:account, initially_funded_at: Time.now.utc) }
  let(:perform) { described_class.new.perform(account_id: account.id) }

  before do
    account.account_ownerships.last.destroy
    account.users.first.update(push_balance_updates: true)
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

  it 'creates a low balance event for an eligible account if provided an id' do
    expect(account).to receive(:raw_balance_data).at_least(1).times.and_return(
      OpenStruct.new(available_balance: 0)
    )
    expect(Account).to receive(:find_by).with(id: account.id).and_return account
    expect { perform }.to change(ActivityEvent, :count).by(1)
    evt = ActivityEvent.last
    expect(evt.event).to eq 'low_balance_update'
    expect(evt.user).to eq account.users.first
    expect(evt.meta).to eq({ 'id' => account.id, 'balance' => 0 })
  end

  it 'creates a normal balance event for an eligible unfunded account ' do
    account.update(initially_funded_at: nil)
    expect(account).to receive(:raw_balance_data).at_least(1).times.and_return(
      OpenStruct.new(available_balance: 0)
    )
    expect(Account).to receive(:find_by).with(id: account.id).and_return account
    expect { perform }.to change(ActivityEvent, :count).by(1)
    evt = ActivityEvent.last
    expect(evt.event).to eq 'balance_update'
    expect(evt.user).to eq account.users.first
    expect(evt.meta).to eq({ 'id' => account.id, 'balance' => 0 })
  end

  it 'creates a low bill reserve balance event for an eligible account if provided an id' do
    account.update(bill_reserve_target_in_cents: 10_000)
    expect(account).to receive(:raw_balance_data).at_least(1).times.and_return(
      OpenStruct.new(available_balance: 100)
    )
    expect(Account).to receive(:find_by).with(id: account.id).and_return account
    expect { perform }.to change(ActivityEvent, :count).by(1)
    evt = ActivityEvent.last
    expect(evt.event).to eq 'low_bill_reserve_update'
    expect(evt.user).to eq account.users.first
    expect(evt.meta).to eq({ 'id' => account.id, 'balance' => 100 })
  end

  it 'creates an normal balance event for an eligible account if provided an id' do
    expect(account).to receive(:raw_balance_data).at_least(1).times.and_return(
      OpenStruct.new(available_balance: 1)
    )
    expect(Account).to receive(:find_by).with(id: account.id).and_return account
    expect { perform }.to change(ActivityEvent, :count).by(1)
    evt = ActivityEvent.last
    expect(evt.event).to eq 'balance_update'
    expect(evt.user).to eq account.users.first
    expect(evt.meta).to eq({ 'id' => account.id, 'balance' => 1 })
  end

  it 'safely fails if the account doesnt exist' do
    expect_any_instance_of(Accounts::Updater).to_not receive(:process)
    expect { described_class.new.perform(account_id: 1234) }.to_not raise_error
  end

  it 'enqueues a job for each account where the user is subscribed to update' do
    account2 = create(:account)
    account2.account_ownerships.last.destroy
    account2.users.first.update(push_balance_updates: false)
    expect(Accounts::BalanceNotificationJob).to receive(:perform_later).with(
      account_id: account.id
    )
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
