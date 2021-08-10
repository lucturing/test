require 'rails_helper'

RSpec.describe Reports::MonthlyFeeJob, type: :job do
  include ActiveJob::TestHelper
  let!(:admin) do
    Admin.create(email: 'kevin@askzeta.com', password: 'P@ssw0rd')
  end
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
    expect(r.name).to eq 'fees_csv'
    expect(r.generation_date).to eq 1.month.ago.end_of_month.to_date
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
