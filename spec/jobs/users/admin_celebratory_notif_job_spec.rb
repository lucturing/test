require 'rails_helper'

RSpec.describe Users::AdminCelebratoryNotifJob, type: :job do
  include ActiveJob::TestHelper

  let(:perform) { described_class.new.perform(count: 10) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
