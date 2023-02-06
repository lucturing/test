require 'rails_helper'

RSpec.describe Holidays::BankHolidayJob, type: :job do
  include ActiveJob::TestHelper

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

  it 'creates no activity event if a holiday does not occur tomorrow' do
    Timecop.freeze(Time.parse('2023-02-01 05:00:00 -0500')) do
      expect(ActivityEvent).to_not receive(:create)
      perform
    end
  end

  context 'one day before new years' do
    let(:perform) do
      # New Year's was on a Sunday
      Timecop.freeze(Time.parse('2023-01-01 05:00:00 -0500')) do
        described_class.new.perform
      end
    end

    it 'creates an activity event for each user for all accounts' do
      acct1 = create(:account)
      acct2 = create(:account)
      users = User.joins(:accounts)
      users.map do |user|
        expect(::Holidays::BankHolidayJob).to receive(:perform_later).with(
          user_id: user.id
        )
      end
      perform
    end

    context 'with a user ID' do
      let(:user) { create :user }

      it 'creates an activity event for the specified user' do
        expect(ActivityEvent).to receive(:create!).with(
          event: Activity::Holidays::BankHoliday::EVENT,
          user: user
        )

        Timecop.freeze(Time.parse('2023-01-01 05:00:00 -0500')) do
          described_class.new.perform(user_id: user.id)
        end
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
