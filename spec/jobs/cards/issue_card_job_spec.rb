require 'rails_helper'

RSpec.describe Cards::IssueCardJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account, tp_id: 'abc123') }
  let(:user) { account.users.first }
  let(:cir) do
    CardIssueRecord.create(
      user: user, account: account, idempotency_key: '1234'
    )
  end
  let(:perform) { described_class.new.perform(id: cir.id) }

  before { user.update(tp_person_id: '321cba') }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in urgent queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  it 'issues a new card' do
    creator = Treasury::Card.new
    expect(creator).to receive(:issue_for_person_to_account).with(
      person_id: '321cba', account_id: 'abc123', idempotency_key: '1234'
    ).and_return true
    expect(Treasury::Card).to receive(:new).and_return creator
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
