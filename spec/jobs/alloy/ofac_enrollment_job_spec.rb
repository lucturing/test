require 'rails_helper'

RSpec.describe Alloy::OfacEnrollmentJob, type: :job do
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
    expect(Vault::Interfaces::Alloy::OfacScreening).to receive_message_chain(
      :new,
      :enroll
    ).with(person_application_id: pa.id)
    perform
  end

  it 'does not enroll the person application in ofac screening if it does not exist' do
    expect(Vault::Interfaces::Alloy::OfacScreening).to_not receive(:new)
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
    expect(Vault::Interfaces::Alloy::OfacScreening).to_not receive(:new)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
