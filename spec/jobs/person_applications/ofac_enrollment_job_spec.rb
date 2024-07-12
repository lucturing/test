require 'rails_helper'

RSpec.describe PersonApplications::OfacEnrollmentJob,
               :include_vault_client,
               type: :job do
  include ActiveJob::TestHelper

  let(:pa) do
    create(
      :person_application,
      kyc_datum: create(:kyc_datum, alloy: { entity_token: 'bananas' })
    )
  end
  let(:perform) { described_class.new.perform(person_application_id: pa.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
        described_class
      )
      .once
      .on_queue('low')
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'enrolls the person application in ofac screening' do
    expect { perform }.to change(MonitoringEnrollment, :count).by(1)
  end

  it 'exists gracefully if enrolled_at is not nil' do
    enrollment =
      create(
        :monitoring_enrollment,
        ref: pa,
        enrolled_at: 1.minutes.ago,
        owner: pa.user,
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
        owner: pa.user,
        enrolled_at: nil,
        client: 'alloy',
        monitor_type: 'ofac'
      )
    expect { perform }.to change { enrollment.reload.enrolled_at }.from(nil)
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
      owner: pa.user,
      monitor_type: 'ofac',
      enrolled_at: Time.current
    )
    expect(vault_client.ofac_screening_api).to_not receive(:enroll)
    perform
  end

  it 'retries if the entity token is not yet available' do
    pa.kyc_datum.update(alloy: {})
    expect { perform }.to raise_error(SafeJobRetryError)
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
