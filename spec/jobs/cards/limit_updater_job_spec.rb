require 'rails_helper'

RSpec.describe Cards::LimitUpdaterJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:card) { create(:card, account: account, user: account.users.first) }

  let(:perform) { described_class.new.perform(id: card.id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'updates a single card if provided an id' do
    expect(Card).to receive(:find_by).with(id: card.id).and_return(card)
    expect(card).to receive(:update_risk_limits)
    perform
  end

  it 'triggers the enqueuer if no card id is specified' do
    expect(Cards::Updater).to receive(:enqueue_eligible_for_limit_update)
    described_class.new.perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
