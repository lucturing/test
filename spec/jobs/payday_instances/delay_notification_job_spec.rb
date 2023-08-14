require 'rails_helper'

RSpec.describe PaydayInstances::DelayNotificationJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) { create(:paycheck, account: account) }
  let!(:paycheck_rule) { create(:paycheck_rule, paycheck: paycheck) }
  let!(:payday_instance) { paycheck_rule.payday_instances.last }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  context 'without an id provided' do
    it 'enqueues a job for each ready to expire instance' do
      payday_instance.update(process_on: 1.day.ago)
      expect(described_class).to receive(:perform_later).with(
        id: payday_instance.id
      )
      described_class.new.perform
    end
  end

  context 'with an id provided' do
    let(:subject) { described_class.new.perform(id: payday_instance.id) }

    it 'sends a notification to each member of the team' do
      expect { subject }.to change {
        ActivityEvent.where(event: 'payday_delayed', user: account.team.members)
          .count
      }.by(account.team.members.count)
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
