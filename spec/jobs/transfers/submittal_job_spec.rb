require 'rails_helper'

RSpec.describe Transfers::SubmittalJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator: user) }
  let(:transfer) do
    create(
      :transfer,
      amount_in_cents: 500, from: account, to: cp, creator: user
    )
  end

  let(:perform) { described_class.new.perform(transfer_id: transfer.id) }

  before do
    AccessibleCounterparty.create(
      counterparty: cp, user: user, added_by_id: user
    )
  end

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in the urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'processes a transfer if provided an id' do
    expect(Transfer).to receive(:find_by).with(id: transfer.id).and_return(
      transfer
    )
    updater = Transfers::Processor.new(transfer: transfer)
    expect(updater).to receive(:process)
    expect(Transfers::Processor).to receive(:new).with(
      transfer: transfer
    ).and_return updater
    perform
  end

  it 'raises an error if the transfer doesnt exist' do
    expect_any_instance_of(Transfers::Processor).to_not receive(:process)
    expect { described_class.new.perform(transfer_id: 1234) }.to raise_error(
      Transfers::ProcessingError,
      'id 1234 could not be found'
    )
  end

  it 'enqueues processors if no transfer id is specified' do
    expect(Transfer).to receive(:enqueue_ready_transfers).and_call_original
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
