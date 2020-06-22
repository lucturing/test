require 'rails_helper'

RSpec.describe AccountApplications::SubmissionJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create(:user) }
  let(:app) { create(:account_application, user_ids: [user.id]) }

  let(:perform) { described_class.new.perform(id: app.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'submits the application if its valid' do
    expect(app).to receive(:valid_for_submission?).and_return true
    expect(app).to receive(:update_tp_status)
    expect(AccountApplication).to receive(:find_by).with(
      id: app.id
    ).and_return app
    perform
  end

  it 're-enqueues the job if the application status isnt completed' do
    expect(app).to receive(:valid_for_submission?).and_return true
    expect(app).to receive(:update_tp_status).and_call_original
    expect_any_instance_of(Treasury::Apply).to receive(
      :retrieve
    ).and_return OpenStruct.new(status: 'submitted')
    expect(AccountApplication).to receive(:find_by).with(
      id: app.id
    ).and_return app
    expect(described_class).to receive_message_chain(:set, :perform_later).with(
      id: app.id
    )
    perform
  end

  it 'raises an error if the application isnt valid' do
    expect_any_instance_of(AccountApplication).to receive(
      :valid_for_submission?
    ).and_return false
    expect { perform }.to raise_error InvalidAccountApplicationError
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
