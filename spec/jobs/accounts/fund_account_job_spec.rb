require 'rails_helper'

RSpec.describe Accounts::FundAccountJob, type: :job do
  include ActiveJob::TestHelper
  let!(:unfunded_five_day) do
    create(
      :account,
      created_at: 5.days.ago.beginning_of_day, initially_funded_at: nil
    )
  end
  let!(:unfunded_fifteen_day) do
    create(
      :account,
      created_at: 15.days.ago.beginning_of_day, initially_funded_at: nil
    )
  end
  let!(:funded_fifteen_day) do
    create(
      :account,
      created_at: 15.days.ago.beginning_of_day,
      initially_funded_at: Time.now.utc
    )
  end
  let!(:funded_five_day) do
    create(
      :account,
      created_at: 5.days.ago.beginning_of_day, initially_funded_at: Time.now.utc
    )
  end
  let!(:unfunded_fifteen_day_with_xfer) do
    create(
      :account,
      created_at: 15.days.ago.beginning_of_day, initially_funded_at: nil
    )
  end
  let!(:unfunded_five_day_with_xfer) do
    create(
      :account,
      created_at: 5.days.ago.beginning_of_day, initially_funded_at: nil
    )
  end

  let!(:Transfer) do
    create(
      :transfer,
      creator: unfunded_fifteen_day_with_xfer.users.first,
      to: unfunded_fifteen_day_with_xfer,
      amount_in_cents: 100,
      from:
        create(
          :counterparty,
          creator: unfunded_fifteen_day_with_xfer.users.first
        )
    )
  end

  let!(:Transfer2) do
    create(
      :transfer,
      creator: unfunded_five_day_with_xfer.users.first,
      to: unfunded_five_day_with_xfer,
      amount_in_cents: 100,
      from:
        create(:counterparty, creator: unfunded_five_day_with_xfer.users.first)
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
    it 'creates an activity event for eligible accounts that are 5 days old' do
      expect { described_class.new.send_five_day }.to change(
        ActivityEvent,
        :count
      ).by(2)
      events = ActivityEvent.last(2)
      expect(events.map(&:event).uniq).to eq %w[account_not_yet_funded]
      expect(events.map(&:user)).to match_array unfunded_five_day.users.to_a
      expect(events.map(&:meta).uniq).to eq [{ 'id' => unfunded_five_day.id }]
    end
  end

  describe '#send_fifteen_day' do
    it 'creates an activity event for eligible accounts that are 15 days old' do
      expect { described_class.new.send_fifteen_day }.to change(
        ActivityEvent,
        :count
      ).by(2)
      events = ActivityEvent.last(2)
      expect(events.map(&:event).uniq).to eq %w[account_not_yet_funded]
      expect(events.map(&:user)).to match_array unfunded_fifteen_day.users.to_a
      expect(events.map(&:meta).uniq).to eq [
           { 'id' => unfunded_fifteen_day.id }
         ]
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
