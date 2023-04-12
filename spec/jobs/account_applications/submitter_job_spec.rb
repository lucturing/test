require 'rails_helper'

RSpec.describe AccountApplications::SubmitterJob, type: :job do
  include ActiveJob::TestHelper
  let!(:pa) do
    create :person_application, bank_client: :fbo, user: create(:user)
  end
  let(:aa) { create(:account_application, :individual) }

  let(:perform) { described_class.new.perform(id: aa.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'submits the app' do
    expect(aa).to receive(:submit)
    expect(AccountApplication).to receive(:find_by).with(
      id: aa.id
    ).and_return aa
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
