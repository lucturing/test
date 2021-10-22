require 'rails_helper'

RSpec.describe Fraud::SubmitOnboardingDataJob, type: :job do
  include ActiveJob::TestHelper

  let(:user) { create :user }
  let(:perform) { described_class.new.perform(user_id: user.id) }

  before { user.profile.update!(ssn_token: 'tkn_12345') }

  it 'enqueues the job' do
    expect { described_class.perform_later(user_id: 1) }.to have_enqueued_job(
        described_class
      )
      .with(user_id: 1)
      .on_queue(:low)
  end

  it 'enqueues the job for unsynced users when user ID is not provided' do
    user.update!(fraud_synced_at: Time.current)
    accountless_user = create :user
    other_user = create :user, :with_account

    expect { described_class.new.perform }.to have_enqueued_job(described_class)
      .with(user_id: other_user.id)
      .on_queue(:low)
  end

  it 'submits onboarding info when user ID provided' do
    expect(Fraud::SubmitOnboardingData).to receive(:new)
      .with(user: user)
      .and_return(double(process: true))

    perform
  end

  it 'exits if user has no SSN token' do
    user.profile.update_columns(ssn_token: nil)
    expect(Fraud::SubmitOnboardingData).to_not receive(:new)

    perform
  end

  it 'retries if the risk assessment fails' do
    expect(Fraud::SubmitOnboardingData).to receive(:new)
      .with(user: user)
      .and_return(double(process: false))

    expect { perform }.to raise_error(SafeJobRetryError)
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
