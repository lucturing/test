require 'rails_helper'

RSpec.describe CheckDeposits::PendingNotifierJob, type: :job do
  include ActiveJob::TestHelper
  let!(:user) { create(:user, :with_partner, :with_account) }
  let(:account) { user.accounts.last }
  let(:status) { CheckDeposit::PENDING_STATUS }

  let!(:deposit) do
    create(:check_deposit, tp_status: status, account: account, creator: user)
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

  context 'at least 5 minutes after the tp_status on the check deposit is set to pending' do
    it 'creates a PENDING activity event' do
      expect {
        described_class.new.perform(check_deposit_id: deposit.id)
      }.to change { ActivityEvent.count }.by(1)

      expect(
        ActivityEvent
          .where(event: Activity::CheckDeposits::Pending::EVENT)
          .pluck(:user_id)
      ).to match_array [user.id]
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
