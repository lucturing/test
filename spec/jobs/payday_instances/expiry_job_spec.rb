require 'rails_helper'

RSpec.describe PaydayInstances::ExpiryJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) { create(:paycheck, account: account) }
  let!(:paycheck_rule) { create(:paycheck_rule, paycheck: paycheck) }
  let!(:payday_instance) { paycheck_rule.payday_instances.last }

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
      payday_instance.update(process_on: 6.days.ago)
      expect(PaydayInstances::ExpiryJob).to receive(:perform_later).with(
        id: payday_instance.id
      )
      described_class.new.perform
    end
  end

  context 'with an id provided' do
    let(:subject) { described_class.new.perform(id: payday_instance.id) }

    it 'runs the payday expirer' do
      expirer = PaydayInstances::Expirer.new(payday_instance: payday_instance)
      expect(expirer).to receive(:process)
      expect(PaydayInstances::Expirer).to receive_message_chain(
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
