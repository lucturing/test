require 'rails_helper'

RSpec.describe Mailers::OverdrawnReminderMailerJob, type: :job do
  include ActiveJob::TestHelper
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }

  let(:snapshot) do
    create(
      :balance_snapshot,
      obj: account,
      recorded_at: 3.days.ago.beginning_of_day,
      available_balance: -100
    )
  end

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
