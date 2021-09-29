# == Schema Information
#
# Table name: recurring_transfers
#
#  id                 :bigint           not null, primary key
#  amount_in_cents    :integer          not null
#  day_one            :integer
#  day_two            :integer
#  deleted_at         :datetime
#  frequency          :string           not null
#  from_type          :string           not null
#  limit_type         :string
#  month_one          :integer
#  month_two          :integer
#  provider           :string
#  starts_at          :datetime         not null
#  to_type            :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :integer
#  creator_id         :integer          not null
#  deleted_by_id      :integer
#  from_id            :integer          not null
#  original_object_id :integer
#  to_id              :integer          not null
#
# Indexes
#
#  index_recurring_transfers_on_account_id             (account_id)
#  index_recurring_transfers_on_creator_id             (creator_id)
#  index_recurring_transfers_on_frequency              (frequency)
#  index_recurring_transfers_on_from_id_and_from_type  (from_id,from_type)
#  index_recurring_transfers_on_provider               (provider)
#  index_recurring_transfers_on_to_id_and_to_type      (to_id,to_type)
#

require 'rails_helper'

RSpec.describe RecurringTransfer, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end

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
      Timecop.freeze(1.month.ago) { subject.create_next_transfer }
      Timecop.freeze(1.month.from_now) { subject.create_next_transfer }
      expect(subject.transfers.count).to eq 2
      correct =
        subject
          .transfers
          .where('process_on >= ?', Time.now.utc)
          .order(process_on: :asc)
          .first
      expect(subject.next_transfer).to eq correct
    end
  end

  describe '#schedule_calc' do
    it 'returns the schedule object' do
      expect(RecurringSchedule).to receive(:new)
        .with(obj: subject)
        .and_call_original
      expect(subject.schedule_calc).to be_a RecurringSchedule
    end
  end

  describe '#create_next_transfer' do
    let(:rt) do
      create(
        :recurring_transfer,
        from: goal,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        frequency: 'monthly',
        day_one: Date.current.day
      )
    end

    it 'is called on create' do
      xfer =
        build(
          :recurring_transfer,
          from: goal,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          frequency: 'monthly',
          day_one: Date.current.day
        )
      expect(xfer).to receive(:create_next_transfer)
      xfer.save
    end

    it 'does nothing if the recurring isnt active' do
      rt.update(deleted_at: Time.now.utc)
      expect { rt.create_next_transfer }.to_not change(Transfer, :count)
    end

    it 'doesnt create a duplicate transfer if the current date already exists but makes the next if the next date is today' do
      next_date = rt.schedule_calc.next_date
      Timecop.freeze(next_date.beginning_of_day) do
        expect(rt.transfers.where(process_on: next_date).count).to eq 1
        expect { rt.create_next_transfer }.to change(Transfer, :count).by(1)
        expect(rt.transfers.count).to eq 2
        expect(rt.transfers.pluck(:process_on)).to match_array [
                      next_date,
                      rt.schedule_calc.date_after_next
                    ]
      end
    end

    it 'doesnt create a duplicate transfer if the current date already exists' do
      rt =
        create(
          :recurring_transfer,
          from: goal,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          frequency: 'monthly',
          day_one: 1.day.ago.day
        )
      next_date = rt.schedule_calc.next_date
      expect(rt.transfers.where(process_on: next_date).count).to eq 1
      expect { rt.create_next_transfer }.to_not change(Transfer, :count)
      expect(rt.transfers.count).to eq 1
      expect(rt.transfers.pluck(:process_on)).to match_array [next_date]
    end

    it 'creates a transfer with expected arguments (standard since its book first)' do
      t = subject.transfers.first
      expect(t.amount_in_cents).to eq subject.amount_in_cents
      expect(t.process_on).to eq subject.schedule_calc.next_date
      expect(t.from).to eq subject.from
      expect(t.to).to eq subject.to
      expect(t.creator).to eq subject.creator
      expect(t.service).to eq Transfer::DEFAULT_SERVICE
    end

    it 'creates a transfer with expected arguments (standard since its external first)' do
      rt =
        create(
          :recurring_transfer,
          from: create(:counterparty, creator: user),
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          frequency: 'monthly',
          day_one: 1
        )
      t = rt.transfers.first
      expect(t.amount_in_cents).to eq rt.amount_in_cents
      expect(t.process_on).to eq rt.schedule_calc.next_date
      expect(t.from).to eq rt.from
      expect(t.to).to eq rt.to
      expect(t.creator).to eq rt.creator
      expect(t.service).to eq Transfer::SAMEDAY_SERVICE
    end

    it 'creates the correct next transfer for a monthly on the day of processing successfully' do
      rt = nil
      Timecop.freeze('2021-07-01 00:00:00') do
        rt =
          create(
            :recurring_transfer,
            from: account,
            to: goal,
            creator: user,
            amount_in_cents: 10,
            frequency: 'semi_monthly',
            day_one: 15,
            day_two: 30,
            month_one: nil,
            month_two: nil,
            starts_at: Time.parse('2021-07-14 00:00:00')
          )
        expect(rt.transfers.count).to eq 1
        expect(rt.transfers.first.process_on).to eq Date.parse('2021-07-15')
      end

      xfer = rt.transfers.first
      Timecop.freeze("#{xfer.process_on} 18:00:00") do
        allow_any_instance_of(Account).to receive(
          :raw_balance_data
        ).and_return OpenStruct.new(
                                                current_balance: 100,
                                                available_balance: 1000
                                              )
        Transfers::Processor.new(transfer: xfer).process
        xfer.reload
        expect(xfer.status).to_not eq 'canceled'
        rt.reload
        expect(rt.transfers.count).to eq 2
        new_xfer = rt.transfers.where.not(id: xfer.id).first
        expect(new_xfer.process_on).to eq Date.parse('2021-07-30')
      end
    end

    it 'creates the correct next transfer for a monthly on the day of processing unsuccessfully' do
      rt = nil
      Timecop.freeze('2021-07-01 00:00:00') do
        rt =
          create(
            :recurring_transfer,
            from: account,
            to: goal,
            creator: user,
            amount_in_cents: 10,
            frequency: 'semi_monthly',
            day_one: 15,
            day_two: 30,
            month_one: nil,
            month_two: nil,
            starts_at: Time.parse('2021-07-14 00:00:00')
          )
        expect(rt.transfers.count).to eq 1
        expect(rt.transfers.first.process_on).to eq Date.parse('2021-07-15')
      end
      xfer = rt.transfers.first
      Timecop.freeze("#{xfer.process_on} 18:00:00") do
        allow_any_instance_of(Account).to receive(
          :raw_balance_data
        ).and_return OpenStruct.new(current_balance: 0, available_balance: 0)
        Transfers::Processor.new(transfer: xfer).process
        xfer.reload
        expect(xfer.status).to eq 'canceled'
        rt.reload
        expect(rt.transfers.count).to eq 2
        new_xfer = rt.transfers.where.not(id: xfer.id).first
        expect(new_xfer.process_on).to eq Date.parse('2021-07-30')
      end
    end

    it 'creates the correct next transfer for a semi_monthly' do
      rt = nil
      Timecop.freeze('2021-04-06 13:07:53.082174') do
        rt =
          create(
            :recurring_transfer,
            from: account,
            to: goal,
            creator: user,
            amount_in_cents: 10_000,
            frequency: 'semi_monthly',
            day_one: 1,
            day_two: 15,
            month_one: nil,
            month_two: nil,
            starts_at: Time.parse('2021-04-06 00:00:00')
          )
        expect(rt.transfers.count).to eq 1
        expect(rt.transfers.first.process_on).to eq Date.parse('2021-04-15')
      end
      xfer = rt.transfers.first
      Timecop.freeze("#{xfer.process_on} 18:00:00") do
        allow_any_instance_of(Account).to receive(
          :raw_balance_data
        ).and_return OpenStruct.new(
                                                current_balance: 1_000_000,
                                                available_balance: 100_000
                                              )
        Transfers::Processor.new(transfer: xfer).process
        xfer.reload
        expect(xfer.status).to_not eq 'canceled'
        rt.reload
        expect(rt.transfers.count).to eq 2
        new_xfer = rt.transfers.where.not(id: xfer.id).first
        expect(new_xfer.process_on).to eq Date.parse('2021-05-01')
      end
    end
  end
end
