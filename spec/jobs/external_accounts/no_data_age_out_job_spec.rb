require 'rails_helper'

RSpec.describe ExternalAccounts::NoDataAgeOutJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:ea) do
    create :external_account,
           name: 'Awesome',
           creator_id: user.id,
           created_at: 15.days.ago,
           linked: true,
           last_data_update_at: nil,
           next_payment_due_date: nil
  end
  let!(:bill) { create(:bill, source: ea, creator: user) }

  let(:perform) { described_class.new.perform }

  describe '#perform' do
    it 'enqueues the job' do
      expect { described_class.perform_later }.to change(
        ActiveJob::Base.queue_adapter.enqueued_jobs,
        :size
      ).by(1)
    end

    it 'is in low queue' do
      expect(described_class.new.queue_name).to eq('low')
    end

    it 'creates an activity event' do
      expect(ActivityEvent).to receive(:create)
        .with(
          event: 'external_account_no_data',
          user: user,
          meta: {
            id: ea.id
          }
        )
        .and_call_original

      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
