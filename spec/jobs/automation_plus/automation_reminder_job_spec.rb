require 'rails_helper'

RSpec.describe AutomationPlus::AutomationReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:automation) { create(:automation) }
  let(:automation_rule) { create(:automation_rule, automation: automation) }
  let!(:automation_instance_tomorrow) do
    automation_rule
      .automation_instances
      .first
      .tap { |pi| pi.update(process_on: Date.current + 1.day) }
  end

  let!(:automation_instance_today) do
    create(
      :automation_instance,
      automation_rule: automation_rule,
      process_on: Date.current
    )
  end
  let!(:automation_instance_tomorrow) do
    automation_rule
      .automation_instances
      .first
      .tap { |pi| pi.update(process_on: Date.current + 1.day) }
  end
  let!(:automation_instance_later) do
    create(
      :automation_instance,
      automation_rule: automation_rule,
      process_on: Date.current + 2.days
    )
  end
  let(:automation_instance_id) { nil }
  let(:perform) do
    described_class.new.perform(automation_instance_id: automation_instance_id)
  end

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  context 'when automation_instance_id is present' do
    let(:automation_instance_id) { automation_instance_today.id }
    it 'sends notifications to the team' do
      expect(ActivityEvent).to receive(:create).exactly(2).times
      perform
    end
  end

  context 'when automation_instance_id is not present' do
    it 'enqueues more jobs' do
      expect { described_class.new.perform }.to enqueue_job(described_class)
        .once
        .with(automation_instance_id: automation_instance_tomorrow.id)
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
