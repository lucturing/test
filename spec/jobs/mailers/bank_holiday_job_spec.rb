require 'rails_helper'

RSpec.describe Mailers::BankHolidayJob, type: :job do
  include ActiveJob::TestHelper
  let(:perform) { described_class.new.perform(user_id: user.id) }
  let(:today) { Time.parse('2023-06-15 05:00:00 -0500') }
  let(:user) { create :user }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .on_queue(:low)
  end

  context 'its a holiday in four days' do
    it 'sends the appropriate mailer' do
      Timecop.freeze(today) do
        expect(BankHolidayMailer).to receive(:bank_holiday)
          .with(user, date: Date.parse('2023-06-19')) { double(deliver: true) }
        perform
      end
    end

    context 'no user ID passed' do
      it 'enqueues a job for user w/open accounts' do
        Timecop.freeze(today) do
          acct1 = create(:account)
          acct2 = create(:account)
          users = User.joins(:accounts)
          users.map do |user|
            expect(::Mailers::BankHolidayJob).to receive(:perform_later).with(
              user_id: user.id
            )
          end
          described_class.new.perform
        end
      end
    end
  end

  context 'its not a holiday in four days' do
    let(:today) { Time.parse('2023-06-16 05:00:00 -0500') }
    it 'does not send the mailer' do
      Timecop.freeze(today) do
        expect(BankHolidayMailer).to_not receive(:bank_holiday)
        perform
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
