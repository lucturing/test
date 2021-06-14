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
    client = Vault::Client.new(context: 'miser')
    expect(client).to receive_message_chain(:health_check_api, :get)
    expect(Vault::Client).to receive(:new).with(
      context: Vault::Client::TP_MISER_KEY
    ).and_return client
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
