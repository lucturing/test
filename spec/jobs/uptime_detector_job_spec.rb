require 'rails_helper'

RSpec.describe UptimeDetectorJob, type: :job do
  include ActiveJob::TestHelper

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in the urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'triggers the uptime checker' do
    expect(Vault::Interfaces::Treasury::HealthCheck).to receive(
      :get
    ).and_return true
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
