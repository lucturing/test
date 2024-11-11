require 'rails_helper'

RSpec.describe Statements::GenerateJob, type: :job do
  include ActiveJob::TestHelper

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  context 'account_id is present', :include_vault_client do
    before { allow_any_instance_of(Statements::Upserter).to receive(:process) }
    it 'triggers the upserter' do
      month = 1.month.ago.month
      year = 1.month.ago.year
      user = create(:user)
      account = create(:account, owners: [user])
      account.monthly_account_snapshots.create(
        month:,
        year:,
        starting_current_balance_in_cents: 100_00
      )

      expect(Statements::Upserter).to receive(:new)
        .with(
          account:,
          month:,
          year:
        )
        .and_call_original

      described_class.new.perform(
        account_id: account.id,
        month:,
        year:
      )
    end
  end

  context 'account id is not present' do
    it 'triggers the enqueue all account monthly statements' do
      month = 1.month.ago.month
      year = 1.month.ago.year

      expect(Statement).to receive(:enqueue_all_account_monthly_statements)
        .with(month:, year:)
      described_class.new.perform
    end
  end
end
