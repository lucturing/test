require 'rails_helper'

RSpec.describe Referrals::PayoutJob, type: :job do
  include ActiveJob::TestHelper
  let(:log_id) { nil }

  let_it_be(:process_today) do
    create :referral_log, :converted_full, process_on: Date.current
  end
  let_it_be(:also_process_today) do
    create :referral_log, :converted_full, process_on: Date.current
  end
  let_it_be(:process_yesterday) do
    create :referral_log, :converted_full, process_on: 1.day.ago
  end
  let_it_be(:processed) do
    create :referral_log, :converted_full, :processed, process_on: Date.current
  end
  let_it_be(:invalid) do
    create :referral_log, :invalid, process_on: Date.current
  end

  subject(:job) { described_class.new(referral_log_id: log_id) }
  before { clear_enqueued_jobs }

  it 'queues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .on_queue(:low)
  end

  context 'when ID is nil' do
    it 'enqueues jobs for all processable referral logs' do
      expect { subject.perform_now }.to enqueue_job(described_class)
        .with(referral_log_id: process_today.id)
        .with(referral_log_id: also_process_today.id)
    end
  end

  context 'when ID is provided' do
    let(:log_id) { process_today.id }

    it 'calls the Payout service' do
      expect(Referrals::Payout).to receive(:new)
        .with(referral_log: process_today)
        .and_return(instance_double('Referrals::Payout', process: true))
      subject.perform_now
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
