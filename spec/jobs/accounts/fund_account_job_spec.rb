require 'rails_helper'

RSpec.describe Accounts::FundAccountJob, type: :job do
  include ActiveJob::TestHelper

  let_it_be(:two_days_ago) { 2.days.ago.beginning_of_day }
  let_it_be(:five_days_ago) { 5.days.ago.beginning_of_day }
  let_it_be(:twelve_days_ago) { 12.days.ago.beginning_of_day }

  let_it_be(:unfunded_two_day) do
    create(:account, created_at: two_days_ago, initially_funded_at: nil)
  end

  let_it_be(:unfunded_five_day) do
    create(:account, created_at: five_days_ago, initially_funded_at: nil)
  end

  let_it_be(:unfunded_twelve_day) do
    create(:account, created_at: twelve_days_ago, initially_funded_at: nil)
  end

  let_it_be(:funded_two_day) do
    create(
      :account,
      created_at: two_days_ago,
      initially_funded_at: Time.current
    )
  end

  let_it_be(:funded_five_day) do
    create(
      :account,
      created_at: five_days_ago,
      initially_funded_at: Time.current
    )
  end

  let_it_be(:funded_twelve_day) do
    create(
      :account,
      created_at: twelve_days_ago,
      initially_funded_at: Time.current
    )
  end

  let_it_be(:unfunded_two_day_with_xfer) do
    create(:account, created_at: two_days_ago, initially_funded_at: nil)
  end

  let_it_be(:unfunded_five_day_with_xfer) do
    create(:account, created_at: five_days_ago, initially_funded_at: nil)
  end

  let_it_be(:unfunded_twelve_day_with_xfer) do
    create(:account, created_at: twelve_days_ago, initially_funded_at: nil)
  end

  let_it_be(:two_day_transfer) do
    create(
      :transfer,
      creator: unfunded_two_day_with_xfer.users.first,
      to: unfunded_two_day_with_xfer,
      amount_in_cents: 100,
      from:
        create(:counterparty, creator: unfunded_two_day_with_xfer.users.first)
    )
  end

  let_it_be(:five_day_transfer) do
    create(
      :transfer,
      creator: unfunded_five_day_with_xfer.users.first,
      to: unfunded_five_day_with_xfer,
      amount_in_cents: 100,
      from:
        create(:counterparty, creator: unfunded_five_day_with_xfer.users.first)
    )
  end

  let_it_be(:twelve_day_transfer) do
    create(
      :transfer,
      creator: unfunded_twelve_day_with_xfer.users.first,
      to: unfunded_twelve_day_with_xfer,
      amount_in_cents: 100,
      from:
        create(
          :counterparty,
          creator: unfunded_twelve_day_with_xfer.users.first
        )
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
    it 'calls to deliver the reminders' do
      obj = described_class.new
      expect(obj).to receive(:send_alerts).with(days_since_open: 1)
      expect(obj).to receive(:send_alerts).with(days_since_open: 2)
      expect(obj).to receive(:send_alerts).with(days_since_open: 5)
      expect(obj).to receive(:send_alerts).with(days_since_open: 7)
      expect(obj).to receive(:send_alerts).with(days_since_open: 10)
      expect(obj).to receive(:send_alerts).with(days_since_open: 12)
      expect(obj).to receive(:send_alerts).with(days_since_open: 15)
      expect(obj).to receive(:send_alerts).with(days_since_open: 22)
      expect(obj).to receive(:send_alerts).with(days_since_open: 30)
      expect(obj).to receive(:send_alerts).with(days_since_open: 45)
      expect(obj).to receive(:send_alerts).with(days_since_open: 60)
      obj.perform
    end

    context 'with an individual account' do
      it 'does not create an activity event 1 day after opening' do
        user = create(:user, pfm_user: create(:pfm_user))
        individual_account =
          create(:account, account_type: 'individual', created_at: 1.days.ago)
        ownership =
          create(:account_ownership, account: individual_account, user: user)
        individual_account.update(user_ids: [user.id])

        expect {
          described_class.new.send_alerts(days_since_open: 1)
        }.to_not change { ActivityEvent.count }
      end
    end
  end

  describe '#send_alerts (2 days since account open)' do
    it 'creates an activity event for eligible accounts that are 2 days old' do
      expect { described_class.new.send_alerts(days_since_open: 2) }.to change(
        ActivityEvent,
        :count
      ).by(2)
      events = ActivityEvent.last(2)
      expect(events.map(&:event).uniq).to eq %w[account_not_yet_funded]
      expect(events.map(&:user)).to match_array unfunded_two_day.users.to_a
      expect(events.map(&:meta).uniq).to eq [
           { 'id' => unfunded_two_day.id, 'days_since_open' => 2 }
         ]
    end
  end

  describe '#send_alerts (5 days since account open)' do
    it 'creates an activity event for eligible accounts that are 5 days old' do
      expect { described_class.new.send_alerts(days_since_open: 5) }.to change(
        ActivityEvent,
        :count
      ).by(2)
      events = ActivityEvent.last(2)
      expect(events.map(&:event).uniq).to eq %w[account_not_yet_funded]
      expect(events.map(&:user)).to match_array unfunded_five_day.users.to_a
      expect(events.map(&:meta).uniq).to eq [
           { 'id' => unfunded_five_day.id, 'days_since_open' => 5 }
         ]
    end
  end

  describe '#send_alerts (12 days since account open)' do
    it 'creates an activity event for eligible accounts that are 12 days old' do
      expect { described_class.new.send_alerts(days_since_open: 12) }.to change(
        ActivityEvent,
        :count
      ).by(2)
      events = ActivityEvent.last(2)
      expect(events.map(&:event).uniq).to eq %w[account_not_yet_funded]
      expect(events.map(&:user)).to match_array unfunded_twelve_day.users.to_a
      expect(events.map(&:meta).uniq).to eq [
           { 'id' => unfunded_twelve_day.id, 'days_since_open' => 12 }
         ]
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
