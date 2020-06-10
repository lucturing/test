require 'rails_helper'

RSpec.describe Users::AnniversaryPromptJob, type: :job do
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

  it 'creates an activity event for every user with an account created 1 month ago who hasnt added their anniversary' do
    user = nil
    Timecop.freeze(1.month.ago) do
      account = create(:account)
      account.users.map { |u| u.profile.update(anniversary: nil) }
      account2 = create(:account)
      account2.users.first.profile.update(anniversary: 2.days.ago)
    end
    expect { perform }.to change(ActivityEvent, :count).by(3)
    expect(ActivityEvent.last.event).to eq 'add_anniversary'
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
