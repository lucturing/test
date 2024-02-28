require 'rails_helper'

RSpec.describe Transfers::Responders::Returned do
  let_it_be(:account) { create(:account) }
  let_it_be(:user) { account.users.first }
  let_it_be(:user) { account.users.second }

  let_it_be(:counterparty) do
    create(:counterparty, creator: user, name: 'Bank of Kev')
  end
  let_it_be(:transfer, reload: true) do
    create(
      :transfer,
      creator: user,
      from: counterparty,
      to: account,
      amount_in_cents: 50_000,
      tp_id: 'ach_123',
      status: 'returned'
    )
  end

  let(:subject) { described_class.new(xfer: transfer) }

  describe '#new' do
    it 'requires the transfer' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    context 'with a recurring transfer' do
      let_it_be(:rt) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'monthly',
          month_one: 1,
          day_one: 1
        )
      end

      before { transfer.update(recurring_transfer: rt) }

      it 'calls to cancel the recurring transfer when present' do
        expect(subject).to receive(:selectively_cancel_recurring)
        subject.process
      end

      it 'cancels the RT if qualified' do
        d = RecurringTransfers::Destroyer.new(recurring_transfer: rt)
        expect(d).to receive(:process)
        expect(d).to receive(:should_cancel_from_failures?).and_return true
        expect(RecurringTransfers::Destroyer).to receive(:new).with(
          recurring_transfer: rt
        ).and_return d
        subject.process
      end
    end

    context 'for normal ach' do
      it 'generates the correct activity events' do
        expect(
          user.activity_events.find_by(
            event: Activity::Transfers::Returned::EVENT
          )
        ).to be_nil
        subject.process
        evt =
          user.activity_events.find_by(
            event: Activity::Transfers::Returned::EVENT
          )
        expect(evt.meta).to eq({ id: transfer.id }.stringify_keys)
      end

      it 'generates an activity event for the initiator and for the partner' do
        expect { subject.process }.to change { ActivityEvent.count }.by(2)
      end
    end

    context 'for paysomeone' do
      before { transfer.update(context: PaySomeone::Query::CONTEXT) }

      it 'generates the correct activity event for the transfer creator' do
        expect(
          user.activity_events.find_by(
            event: Activity::PaySomeone::Returned::EVENT
          )
        ).to be_nil
        subject.process
        evt =
          user.activity_events.reload.find_by(
            event: Activity::PaySomeone::Returned::EVENT
          )
        expect(evt.meta).to eq(
          { id: transfer.id, source_type: 'transfer' }.stringify_keys
        )
      end

      it 'generates an activity event for each account owner' do
        expect { subject.process }.to change { ActivityEvent.count }.by(2)
      end
    end

    context 'when the transfer has disbursements that led to child transactions' do
      let_it_be(:bill_reserve) do
        create(:bill, reserve_mode: :manual, account: account, creator: user)
          .bill_reserve
      end
      let_it_be(:parent) { create(:tran, account: account, transfer: transfer) }
      let_it_be(:child) do
        create(
          :tran,
          account: account,
          transfer: transfer,
          subaccount: bill_reserve,
          parent: parent
        )
      end

      it 'reverts the child transaction if its hold has been released and archives' do
        child.update(hold_released_at: Time.current)
        adj =
          Transactions::SubaccountAdjuster.new(
            tx: child,
            subaccount: bill_reserve
          )
        expect(adj).to receive(:revert).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx: child,
          subaccount: bill_reserve
        ).and_return adj
        subject.process
        expect(child.reload.archived_at).to_not eq nil
        expect(child.archived_reason).to eq 'Transfer was returned'
      end

      it 'doesnt try to revert the child transaction if it hasnt been released but archives' do
        expect(Transactions::SubaccountAdjuster).to_not receive(:new)
        subject.process
        expect(child.reload.archived_at).to_not eq nil
        expect(child.archived_reason).to eq 'Transfer was returned'
      end
    end
  end
end
