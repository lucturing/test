require 'rails_helper'

RSpec.describe Holidays::NewYearsJob, type: :job do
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

  it 'creates no activity events if today is not new years day' do
    Timecop.freeze(Time.now.utc.beginning_of_year + 1.day) do
      expect(ActivityEvent).to_not receive(:create)
      perform
    end
  end

  context 'on new years' do
    let(:perform) do
      Timecop.freeze(Time.now.utc.beginning_of_year) do
        described_class.new.perform
      end
    end

    it 'creates an activity event for each user for all accounts' do
      acct1 = create(:account)
      acct2 = create(:account)
      users = User.joins(:accounts)
      users.map do |user|
        expect(ActivityEvent).to receive(:create).with(
          user: user,
          event: Activity::Holidays::NewYearsDay::EVENT
        )
      end
      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
