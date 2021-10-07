require 'rails_helper'

RSpec.describe Users::HoldPeriodChangedJob, type: :job do
  include ActiveJob::TestHelper

  let(:event_name) { Activity::Accounts::HoldPeriodChanged::EVENT }
  let!(:established_user) { create :user, :with_account }
  let!(:new_user) { create :user, :with_account }
  let(:perform) { described_class.perform_now }

  before { established_user.accounts.last.update!(created_at: 31.days.ago) }

  # DEPRECATED

  # it 'enqueues the job' do
  #   expect { described_class.perform_later }.to have_enqueued_job(
  #     described_class
  #   ).on_queue('low')
  # end

  # it 'creates the event with provided args' do
  #   expect { perform }.to(change { ActivityEvent.count }.by(1))

  #   expect(ActivityEvent.where(event: event_name)).to contain_exactly(
  #     an_object_having_attributes(user: established_user)
  #   )
  # end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
