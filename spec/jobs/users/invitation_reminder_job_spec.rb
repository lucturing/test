require 'rails_helper'

RSpec.describe Users::InvitationReminderJob, type: :job do
  include ActiveJob::TestHelper

  let(:perform) { described_class.new.perform }
  let(:user) { create(:user) }
  let(:user2) { create(:user) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'sends the reminder mailer for each unclaimed invitation over 5 days old' do
    inv1 = create(:invitation, sender: user, created_at: 6.days.ago)
    inv2 = create(:invitation, sender: user2)
    expect(InvitationMailer).to receive_message_chain(:reminder, :deliver)
    perform
  end

  it 'sends the reminder mailer for each unclaimed invitation over 2 days old' do
    inv1 = create(:invitation, sender: user, created_at: 2.days.ago)
    inv2 = create(:invitation, sender: user2)
    expect(InvitationMailer).to receive_message_chain(:reminder, :deliver)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
