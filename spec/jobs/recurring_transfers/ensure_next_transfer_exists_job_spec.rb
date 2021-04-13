require 'rails_helper'

RSpec.describe RecurringTransfers::EnsureNextTransferExistsJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator: user) }
  let(:rt) do
    create(
      :recurring_transfer,
      amount_in_cents: 500,
      from: account,
      to: cp,
      creator: user,
      frequency: 'monthly',
      day_one: Date.today.day,
      starts_at: Time.now.utc
    )
  end

  let(:perform) { described_class.new.perform(id: rt.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in the urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'doesnt do anything if the recurring transfer is no longer active ' do
    rt.update(deleted_at: Time.now.utc)
    expect_any_instance_of(RecurringTransfer).to_not receive(
                                                       :create_next_transfer
                                                     )
    expect { perform }.to_not raise_error
  end

  it 'notifies sentry after fact checking that there is atleast 1 uncanceled future transfer' do
    rt.transfers.destroy_all
    expect_any_instance_of(RecurringTransfer).to receive(
      :create_next_transfer
    ).and_return true
    expect(Raven).to receive(:capture_message).with(
      'Recurring Transfer not generating next instance',
      extra: { recurring_transfer_id: rt.id }
    )
    perform
  end

  it 'raises an error if the recurring transfer doesnt exist' do
    expect_any_instance_of(RecurringTransfer).to_not receive(
                                                       :create_next_transfer
                                                     )
    expect {
      described_class.new.perform(id: 1234)
    }.to raise_error SafeJobRetryError
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
