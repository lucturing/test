require 'rails_helper'

RSpec.describe Users::DirectDepositReminderJob, type: :job do
  include ActiveJob::TestHelper

  let(:event_name) { Activity::Accounts::DirectDepositReminder::EVENT }
  let!(:dirdep_user) { create :user, :with_account }
  let!(:no_dirdep_user) { create :user, :with_account }
  let(:perform) { described_class.perform_now }

  before do
    no_dirdep_user.accounts.last.update!(initially_funded_at: 7.days.ago)
    dirdep_user.accounts.last.update!(initially_funded_at: 7.days.ago)
  end

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  it 'creates the event with provided args' do
    expect { perform }.to(change { ActivityEvent.count }.by(2))

    expect(ActivityEvent.where(event: event_name)).to contain_exactly(
      an_object_having_attributes(user: dirdep_user),
      an_object_having_attributes(user: no_dirdep_user)
    )
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
