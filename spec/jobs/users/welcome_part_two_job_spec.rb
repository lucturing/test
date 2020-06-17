require 'rails_helper'

RSpec.describe Users::WelcomePartTwoJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { Timecop.freeze(1.day.ago) { create(:account) } }
  let!(:user) { account.users.first }
  let!(:user2) { create(:user, created_at: 1.day.ago) }
  let!(:user3) { create(:user) }
  let!(:account3) { create(:account) }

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

  it 'sends the welcome part 2 mailer for each eligible user' do
    mail_obj = UserMailer.welcome_part_two(user: user)
    expect(mail_obj).to receive(:deliver).exactly(2).times
    expect(UserMailer).to receive(:welcome_part_two).exactly(2)
      .times.and_return mail_obj
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
