require 'rails_helper'

RSpec.describe Referrals::FraudAnalysisJob, type: :job do
  include ActiveJob::TestHelper
  let(:log_id) { nil }

  let!(:log) { create :referral_log }
  let!(:flagged_log) { create :referral_log, flag_level: :high_risk }

  subject(:job) { described_class.new(referral_log_id: log_id) }
  before { clear_enqueued_jobs }

  it 'queues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .on_queue(:low)
  end

  context 'when ID is nil' do
    it 'enqueues jobs for all processable referral logs' do
      expect { subject.perform_now }.to enqueue_job(described_class).with(
        referral_log_id: log.id
      )
    end
  end

  context 'when ID is provided' do
    let(:log_id) { flagged_log.id }

    it 'calls the Payout service' do
      expect(Fraud::Referrals::LogAnalyzer).to receive(:new)
        .with(referral_log: flagged_log)
        .and_return(
          instance_double('Fraud::Referrals::LogAnalyzer', process: true)
        )
      subject.perform_now
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
