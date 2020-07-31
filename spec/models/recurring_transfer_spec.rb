# == Schema Information
#
# Table name: recurring_transfers
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  day_one         :integer
#  day_two         :integer
#  deleted_at      :datetime
#  frequency       :string           not null
#  from_type       :string           not null
#  month_one       :integer
#  month_two       :integer
#  starts_at       :datetime         not null
#  to_type         :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  creator_id      :integer          not null
#  deleted_by_id   :integer
#  from_id         :integer          not null
#  to_id           :integer          not null
#
# Indexes
#
#  index_recurring_transfers_on_creator_id             (creator_id)
#  index_recurring_transfers_on_frequency              (frequency)
#  index_recurring_transfers_on_from_id_and_from_type  (from_id,from_type)
#  index_recurring_transfers_on_to_id_and_to_type      (to_id,to_type)
#

require 'rails_helper'

RSpec.describe RecurringTransfer, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) { create(:goal, user_ids: account.user_ids, creator: user) }

  let(:subject) do
    create(
      :recurring_transfer,
      from: goal,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      frequency: 'monthly',
      day_one: 1
    )
  end

  describe '#ensure_start_date' do
    it 'sets the starts at to now if not specified' do
      Timecop.freeze { expect(subject.starts_at.to_i).to eq Time.now.utc.to_i }
    end

    it 'doesnt override the starts at if specified' do
      date = 1.month.from_now
      rt =
        create(
          :recurring_transfer,
          from: goal,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          frequency: 'monthly',
          day_one: 1,
          starts_at: date
        )
      expect(rt.starts_at).to eq date
    end
  end

  describe '#active?' do
    it 'returns true if the subject isnt deleted' do
      expect(subject.active?).to eq true
    end

    it 'returns false if the subject is deleted' do
      subject.deleted_at = Time.now.utc
      expect(subject.active?).to eq false
    end
  end

  describe '#next_transfer' do
    it 'returns the correctly ordered next transfer thats enqueued' do
      expect(subject.transfers.count).to eq 1
      correct = subject.transfers.first
      Timecop.freeze(1.month.ago) { subject.create_next_transfer }
      Timecop.freeze(1.month.from_now) { subject.create_next_transfer }
      expect(subject.transfers.count).to eq 3
      expect(subject.next_transfer).to eq correct
    end
  end

  describe '#schedule_calc' do
    it 'returns the schedule object' do
      expect(RecurringTransfers::Schedule).to receive(:new).with(
        recurring_transfer: subject
      ).and_call_original
      expect(subject.schedule_calc).to be_a RecurringTransfers::Schedule
    end
  end

  describe '#create_next_transfer' do
    it 'is called on create' do
      xfer =
        build(
          :recurring_transfer,
          from: goal,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          frequency: 'monthly',
          day_one: 1
        )
      expect(xfer).to receive(:create_next_transfer)
      xfer.save
    end

    it 'returns false and doesnt create a duplicate transfer if the current date already exists' do
      next_date = subject.schedule_calc.next_date
      expect(subject.transfers.where(process_at: next_date).count).to eq 1
      expect(subject.create_next_transfer).to eq false
      expect(subject.transfers.count).to eq 1
    end

    it 'successfully creates the next transfer for a new date' do
      Timecop.freeze(1.month.from_now) do
        expect { subject.create_next_transfer }.to change(Transfer, :count).by(
          1
        )
      end
    end

    it 'creates a transfer with expected arguments' do
      t = subject.transfers.first
      expect(t.amount_in_cents).to eq subject.amount_in_cents
      expect(t.process_at).to eq subject.schedule_calc.next_date
      expect(t.from).to eq subject.from
      expect(t.to).to eq subject.to
      expect(t.creator).to eq subject.creator
      expect(t.service).to eq Transfer::DEFAULT_SERVICE
    end

    it 'records an activity event for the partner' do
      partner = create(:user)
      xfer =
        create(
          :transfer,
          creator: user, from: goal, to: account, amount_in_cents: 100
        )
      Relationship.create_couple(user: user, partner: partner)
      rxfer =
        build(
          :recurring_transfer,
          from: goal,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          frequency: 'monthly',
          day_one: 1
        )
      expect(rxfer).to receive_message_chain(
        :transfers,
        :create
      ).and_return xfer

      expect(ActivityEvent).to receive(:create).with(
        event: Activity::Transfers::Scheduled::EVENT,
        user: partner,
        meta: { id: xfer.id }
      )
      rxfer.save
    end
  end
end
