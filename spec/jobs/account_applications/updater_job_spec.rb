require 'rails_helper'

RSpec.describe AccountApplications::UpdaterJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create(:user) }
  let(:app) do
    create(:account_application).tap do |obj|
      obj.update(person_applications: [create(:person_application, user: user)])
      obj
    end
  end

  let(:perform) { described_class.new.perform(id: app.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'updates the application data' do
    expect(app).to receive(:update_from_source)
    expect(AccountApplication).to receive(:find_by).with(
      id: app.id
    ).and_return app
    perform
  end

  it 'enqueues updates for manual review' do
    app.update(status: 'manual_review')
    expect(AccountApplications::UpdaterJob).to receive(:perform_later).with(
      id: app.id
    )
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
