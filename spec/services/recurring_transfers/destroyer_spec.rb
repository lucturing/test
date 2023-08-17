require 'rails_helper'

RSpec.describe RecurringTransfers::Destroyer do
  let(:account) { create(:account, :with_limits) }
  let!(:user) { account.users.first }
  let(:counterparty) { create(:counterparty, creator: user) }
  let!(:rt) do
    create(
      :recurring_transfer,
      from: counterparty,
      to: account,
      creator: user,
      month_one: 1,
      day_one: 1,
      frequency: 'monthly',
      starts_at: Time.current
    )
  end

  let(:subject) { described_class.new(recurring_transfer: rt, user: user) }

  describe '#process' do
    it 'archives the RT' do
      expect(rt.deleted_at).to eq nil
      expect(rt.deleted_by_id).to eq nil
      subject.process
      expect(rt.reload.deleted_at).to_not eq nil
      expect(rt.deleted_by_id).to eq user.id
    end

    it 'destroys any unprocessed transfers' do
      xfer = rt.transfers.last
      expect(xfer.present?).to eq true
      subject.process
      expect(Transfer.find_by(id: xfer.id)).to eq nil
    end

    context 'when used as the source for an automation' do
      let!(:automation) { create(:automation, source: rt) }

      it 'deletes the automation' do
        expect { subject.process }.to change { automation.reload.deleted_at }
          .from(nil)
      end
    end
  end

  describe '#should_cancel_from_failures?' do
    it 'returns false if the RT has 1 upcoming transfer' do
      expect(subject.should_cancel_from_failures?).to eq false
    end

    it 'returns true if the RT has 3 consecutive failed transfers' do
      create(
        :transfer,
        recurring_transfer: rt,
        from: rt.from,
        to: rt.to,
        creator: rt.creator,
        process_on: 1.week.ago,
        processed_at: 1.week.ago,
        status: 'returned'
      )
      create(
        :transfer,
        recurring_transfer: rt,
        from: rt.from,
        to: rt.to,
        creator: rt.creator,
        process_on: 2.week.ago,
        processed_at: 1.week.ago,
        status: 'returned'
      )
      create(
        :transfer,
        recurring_transfer: rt,
        from: rt.from,
        to: rt.to,
        creator: rt.creator,
        process_on: 3.week.ago,
        processed_at: 1.week.ago,
        status: 'returned'
      )

      expect(subject.should_cancel_from_failures?).to eq true
    end

    it 'returns false if the RT has 3 failed transfers but one was user canceled in the middle' do
      create(
        :transfer,
        recurring_transfer: rt,
        from: rt.from,
        to: rt.to,
        creator: rt.creator,
        process_on: 1.week.ago,
        processed_at: 1.week.ago,
        status: 'returned'
      )
      create(
        :transfer,
        recurring_transfer: rt,
        from: rt.from,
        to: rt.to,
        creator: rt.creator,
        process_on: 10.days.ago,
        processed_at: 10.days.ago,
        status: 'canceled'
      )
      create(
        :transfer,
        recurring_transfer: rt,
        from: rt.from,
        to: rt.to,
        creator: rt.creator,
        process_on: 2.week.ago,
        processed_at: 1.week.ago,
        status: 'returned'
      )
      create(
        :transfer,
        recurring_transfer: rt,
        from: rt.from,
        to: rt.to,
        creator: rt.creator,
        process_on: 3.week.ago,
        processed_at: 1.week.ago,
        status: 'returned'
      )

      expect(subject.should_cancel_from_failures?).to eq false
    end
  end
end
