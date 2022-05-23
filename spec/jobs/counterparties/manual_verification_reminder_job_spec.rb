require 'rails_helper'

RSpec.describe Counterparties::ManualVerificationReminderJob, type: :job do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }

  let!(:counterparty) do
    create(:counterparty, creator: user, created_at: 1.day.ago)
  end
  let!(:counterparty_dos) do
    create(
      :counterparty,
      creator: user,
      plaid_verification_status: Counterparty::MANUAL_VERIFICATION_KEY,
      created_at: 1.day.ago
    )
  end

  it 'enqueues the job' do
    expect { described_class.perform_later(id: counterparty.id) }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'creates an activity event for the expected counterparty if needing verification' do
    expect(ActivityEvent).to receive(:create)
      .with(
        user: counterparty_dos.creator,
        event: Activity::Counterparties::VerificationReminder::EVENT,
        meta: {
          id: counterparty_dos.id
        }
      )
      .and_call_original

    expect { described_class.new.perform(id: counterparty_dos.id) }.to change(
      ActivityEvent,
      :count
    ).by(1)
  end

  it 'doesnt create an activity event if the counterparty doesnt have a valid status' do
    expect { described_class.new.perform(id: counterparty.id) }.to_not change(
                    ActivityEvent,
                    :count
                  )
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
