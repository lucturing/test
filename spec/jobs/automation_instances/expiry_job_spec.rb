require 'rails_helper'

RSpec.describe AutomationInstances::ExpiryJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) { create(:automation, account: account) }
  let!(:automation_rule) { create(:automation_rule, automation: automation) }
  let!(:automation_instance) { automation_rule.automation_instances.last }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    )
  end

  it 'is in the low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  context 'without an id provided' do
    it 'enqueues a job for each ready to expire instance' do
      automation_instance.update(process_on: 6.days.ago)
      expect(AutomationInstances::ExpiryJob).to receive(:perform_later).with(
        id: automation_instance.id
      )
      described_class.new.perform
    end
  end

  context 'with an id provided' do
    let(:subject) { described_class.new.perform(id: automation_instance.id) }

    it 'runs the automation expirer' do
      expirer =
        AutomationInstances::Expirer.new(
          automation_instance: automation_instance
        )
      expect(expirer).to receive(:process)
      expect(AutomationInstances::Expirer).to receive_message_chain(
        :new
      ).and_return expirer
      subject
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
