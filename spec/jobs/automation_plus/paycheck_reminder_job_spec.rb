require 'rails_helper'

RSpec.describe AutomationPlus::PaycheckReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:paycheck) { create(:paycheck) }
  let(:paycheck_rule) { create(:paycheck_rule, paycheck: paycheck) }
  let!(:payday_tomorrow) do
    paycheck_rule
      .payday_instances
      .first
      .tap { |pi| pi.update(process_on: Date.current + 1.day) }
  end

  let!(:payday_today) do
    create(
      :payday_instance,
      paycheck_rule: paycheck_rule,
      process_on: Date.current
    )
  end
  let!(:payday_tomorrow) do
    paycheck_rule
      .payday_instances
      .first
      .tap { |pi| pi.update(process_on: Date.current + 1.day) }
  end
  let!(:payday_later) do
    create(
      :payday_instance,
      paycheck_rule: paycheck_rule,
      process_on: Date.current + 2.days
    )
  end
  let(:payday_id) { nil }
  let(:perform) { described_class.new.perform(payday_id: payday_id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  context 'when payday_id is present' do
    let(:payday_id) { payday_today.id }
    it 'sends notifications to the team' do
      expect(ActivityEvent).to receive(:create).exactly(2).times
      perform
    end
  end

  context 'when payday_id is not present' do
    it 'enqueues more jobs' do
      expect { described_class.new.perform }.to enqueue_job(described_class)
        .once
        .with(payday_id: payday_tomorrow.id)
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
