require 'rails_helper'

RSpec.describe PaydayInstances::ProcessorJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) { create(:paycheck, account: account) }
  let!(:paycheck_rule) { create(:paycheck_rule, paycheck: paycheck) }
  let!(:payday_instance) { paycheck_rule.payday_instances.last }

  let(:subject) { described_class.new.perform(id: payday_instance.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    )
  end

  it 'is in the urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'runs the payday processor' do
    processor = PaydayInstances::Processor.new(payday_instance: payday_instance)
    expect(processor).to receive(:process)
    expect(PaydayInstances::Processor).to receive_message_chain(
      :new
    ).and_return processor
    subject
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
