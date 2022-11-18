require 'rails_helper'

RSpec.describe Alloy::OfacEnrollmentJob, :include_vault_client, type: :job do
  include ActiveJob::TestHelper

  let(:pa) { create(:person_application) }
  let(:perform) { described_class.new.perform(person_application_id: pa.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'enrolls the person application in ofac screening' do
    client = Vault::Client.new(context: nil)
    expect(client).to receive_message_chain(:ofac_screening_api, :enroll).with(
      person_application_id: pa.id
    )
    expect { perform }.to change(MonitoringEnrollment, :count).by(1)
  end

  it 'exists gracefully if enrolled_at is not nil' do
    enrollment =
      create(
        :monitoring_enrollment,
        ref: pa,
        enrolled_at: 1.minutes.ago,
        user: pa.user,
        client: 'alloy',
        monitor_type: 'ofac'
      )
    expect(enrollment).to_not receive(:update)
    expect { perform }.to_not change(MonitoringEnrollment, :count)
  end

  it 'updates the existing enrollment if it exists and enrolled_at is nil' do
    enrollment =
      create(
        :monitoring_enrollment,
        ref: pa,
        user: pa.user,
        enrolled_at: nil,
        client: 'alloy',
        monitor_type: 'ofac'
      )

    expect(enrollment.enrolled_at).to be_nil
    perform
    expect(enrollment.reload.enrolled_at).to_not be_nil
  end

  it 'does not enroll the person application in ofac screening if the pa does not exist' do
    expect(Vault::Client).to_not receive(:new)
    described_class.new.perform(person_application_id: 123)
  end

  it 'does not enroll the person application in ofac screening if it is already enrolled' do
    create(
      :monitoring_enrollment,
      client: 'alloy',
      ref: pa,
      user: User.find_by(id: pa.user_id),
      monitor_type: 'ofac',
      enrolled_at: Time.now.utc
    )
    expect(Vault::Client).to_not receive(:new)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
