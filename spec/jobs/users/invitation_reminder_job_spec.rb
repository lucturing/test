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

  it 'sends the reminder mailer to both users for each unclaimed invitation over 5 days old' do
    inv =
      create(:invitation, sender: user, created_at: 5.days.ago.beginning_of_day)
    mailer_obj = InvitationMailer.reminder(inv, inv.delivery_email)
    mailer_obj2 = InvitationMailer.reminder(inv, inv.sender.email)
    expect(mailer_obj).to receive(:deliver)
    expect(mailer_obj2).to receive(:deliver)
    expect(InvitationMailer).to receive(:reminder).with(inv, inv.delivery_email)
      .and_return(mailer_obj)
    expect(InvitationMailer).to receive(:reminder).with(inv, inv.sender.email)
      .and_return(mailer_obj2)
    perform
  end

  it 'sends the reminder mailer for each unclaimed invitation over 2 days old' do
    inv =
      create(:invitation, sender: user, created_at: 2.days.ago.beginning_of_day)
    mailer_obj = InvitationMailer.early_reminder(inv)
    expect(mailer_obj).to receive(:deliver)
    expect(InvitationMailer).to receive(:early_reminder).with(inv).and_return(
      mailer_obj
    )
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
