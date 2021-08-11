require 'rails_helper'

RSpec.describe Reports::DailyToplineJob, type: :job do
  include ActiveJob::TestHelper
  let!(:admin) { Admin.create(email: 'will@askzeta.com', password: 'P@ssw0rd') }
  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'creates a report' do
    expect { perform }.to change(Report, :count).by(1)
    r = Report.last
    expect(r.requester).to eq admin
    expect(r.name).to eq 'topline_health_check_csv'
    expect(r.generation_date).to eq Date.current
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
