require 'rails_helper'

RSpec.describe Accounts::FundAccountJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) do
    create(
      :account,
      created_at: 5.days.ago.beginning_of_day..5.days.ago.end_of_day,
      initially_funded_at: nil
    )
  end
  let!(:account2) do
    create(
      :account,
      created_at: 15.days.ago.beginning_of_day..15.days.ago.end_of_day,
      initially_funded_at: nil
    )
  end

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

  describe '#perform' do
    it 'calls to deliver the mailers' do
      obj = described_class.new
      expect(obj).to receive(:send_five_day)
      expect(obj).to receive(:send_fifteen_day)
      obj.perform
    end
  end

  describe '#send_five_day' do
    it 'creates an activity event for eligable accounts that are 5 days old' do
      if Transfer.where(to: account).exists? ||
           CheckDeposit.where(to: account).exists?
        expect(ActivityEvent).to receive(:create).with(
          event: 'account_not_yet_funded', user: account.users.first
        )
        expect(ActivityEvent).to receive(:create).with(
          event: 'account_not_yet_funded', user: account.users.last
        )
        perform
      end
    end
  end

  describe '#send_fifteen_day' do
    it 'creates an activity event for eligable accounts that are 15 days old' do
      if Transfer.where(to: account2).exists? ||
           CheckDeposit.where(to: account2).exists?
        expect(ActivityEvent).to receive(:create).with(
          event: 'account_not_yet_funded', user: account2.users.first
        )
        expect(ActivityEvent).to receive(:create).with(
          event: 'account_not_yet_funded', user: account2.users.last
        )
        perform
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
