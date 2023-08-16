require 'rails_helper'

RSpec.describe AutomationInstances::ProcessorJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) { create(:automation, account: account) }
  let!(:automation_rule) { create(:automation_rule, automation: automation) }
  let!(:automation_instance) { automation_rule.automation_instances.last }

  let(:subject) { described_class.new.perform(id: automation_instance.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    )
  end

  it 'is in the urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'runs the payday processor' do
    processor =
      AutomationInstances::Processor.new(
        automation_instance: automation_instance
      )
    expect(processor).to receive(:process)
    expect(AutomationInstances::Processor).to receive_message_chain(
      :new
    ).and_return processor
    subject
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
