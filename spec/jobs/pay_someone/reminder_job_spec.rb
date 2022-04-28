require 'rails_helper'

RSpec.describe PaySomeone::ReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create :user, :with_account }
  let(:other_user) { create :user, :with_account }

  let(:mailer_double) { double('TransferMailer', deliver: true) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue(:low)
  end

  it 'sends an email to users with transfers sending tomorrow from bill payments' do
    expect(TransferMailer).to receive(:reminder).with.and_return mailer_double
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
