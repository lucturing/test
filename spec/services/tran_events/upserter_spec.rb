require 'rails_helper'

RSpec.describe TranEvents::Upserter do
  let(:account) { create(:account) }
  let(:data) do
    {
      'check_id' => nil,
      'type_source' => nil,
      'amount' => '-28.21',
      'date' => '2021-09-01',
      'wire_id' => nil,
      'desc' => 'SPRI NG 000445264804995 - AUTHORIZATION REQUEST',
      'wire' => nil,
      'book_id' => nil,
      'type' => TranEvent::HOLD_KEY,
      'incoming_wire' => nil,
      'summary' => nil,
      'balance' => '250.00',
      'billpay_payment_id' => nil,
      'id' => 'ttx_11gjz4x2d4gcj2',
      'trace_id' => '6a059092-77dd-4bc4-8aef-b83aa3734326',
      'extended_timestamp' => '2021-09-01T14:52:18Z',
      'ach_id' => nil,
      'fingerprint' => 'ttx_11gjz4x2d4gcj2',
      'check_number' => nil,
      'related_transfer_ids' => []
    }
  end

  let(:subject) { described_class.new(data:, account:) }

  describe 'process' do
    context 'for an ach' do
      let(:xfer) { create(:transfer, account:, tp_id: 'ach_feqjp325i23j') }
      let(:data) do
        {
          'check_id' => nil,
          'type_source' => nil,
          'amount' => '-28.21',
          'date' => '2021-09-01',
          'wire_id' => nil,
          'desc' => 'ACH IN',
          'wire' => nil,
          'book_id' => nil,
          'type' => 'withdrawal',
          'incoming_wire' => nil,
          'summary' => nil,
          'balance' => '250.00',
          'billpay_payment_id' => nil,
          'id' => xfer.tp_id,
          'trace_id' => xfer.tp_id,
          'extended_timestamp' => '2021-09-01T14:52:18Z',
          'ach_id' => xfer.tp_id,
          'fingerprint' => xfer.tp_id,
          'check_number' => nil,
          'related_transfer_ids' => []
        }
      end

      it 'sets pending if the xfer is a credit' do
        data['amount'] = '28.21'
        subject.process
        expect(subject.tx.pending).to eq true
      end

      it 'sets pending false if the xfer is a debit' do
        data['amount'] = '-28.21'
        subject.process
        expect(subject.tx.pending).to eq false
      end
    end

    context 'for an check deposit' do
      let(:check) do
        create(:check_deposit,
               account:,
               amount_in_cents: 50_000,
               creator: account.users.first)
      end
      let(:data) do
        {
          'ach_id' => nil,
          'type_source' => nil,
          'amount' => '225.00',
          'date' => '2021-09-01',
          'wire_id' => nil,
          'desc' => 'CHECK IN',
          'wire' => nil,
          'book_id' => nil,
          'type' => 'deposit',
          'incoming_wire' => nil,
          'summary' => nil,
          'balance' => '250.00',
          'billpay_payment_id' => nil,
          'id' => 'ttx_11gjz4x2d4gcj2',
          'trace_id' => check.tp_id,
          'extended_timestamp' => '2021-09-01T14:52:18Z',
          'check_id' => check.tp_id,
          'fingerprint' => 'ttx_11gjz4x2d4gcj2',
          'check_number' => nil,
          'related_transfer_ids' => []
        }
      end

      it 'sets pending if the released amount of the check is less than the total' do
        data['amount'] = '225.00'
        subject.process
        expect(subject.tx.pending).to eq true
      end

      it 'sets pending false if the released amount of the check is the full amount' do
        data['amount'] = '500.00'
        subject.process
        expect(subject.tx.pending).to eq false
      end

      it 'sets pending false if the released amount of the check is the full amount across 3 transactions' do
        data['amount'] = '225.00'
        subject.process
        expect(subject.tx.pending).to eq true
        data['amount'] = '245.00'
        data['fingerprint'] = data['fingerprint'] + '-1'
        data['id'] = data['fingerprint']
        subject2 = described_class.new(data:, account:)
        subject2.process
        expect(subject2.tx.pending).to eq true
        data['amount'] = '35.00'
        data['fingerprint'] = data['fingerprint'] + '-2'
        data['id'] = data['fingerprint']
        subject3 = described_class.new(data:, account:)
        subject3.process
        expect(subject3.tx.pending).to eq false
      end

      context 'with a subaccount' do
        let!(:goal) { create(:goal, account:) }

        it 'applies the expected amount on a release schedule to the subaccount' do
          check.update(to: goal)
          subject.process
          expect(subject.tx.subaccount_id).to eq goal.id
          expect(LedgerItem.where(source: subject.tx).count).to eq 1
          li = LedgerItem.find_by(source: subject.tx)
          expect(li.credit_amount_in_cents).to eq 22_500
          data['amount'] = '245.00'
          data['fingerprint'] = data['fingerprint'] + '-1'
          data['id'] = data['fingerprint']
          subject2 = described_class.new(data:, account:)
          subject2.process
          expect(LedgerItem.where(source: subject.tx).count).to eq 3
          li = LedgerItem.where(source: subject.tx).order(:id).last
          expect(li.credit_amount_in_cents).to eq 470_00
          expect(li.ending_balance_in_cents).to eq 470_00
          data['amount'] = '30.00'
          data['fingerprint'] = data['fingerprint'] + '-1'
          data['id'] = data['fingerprint']
          subject2 = described_class.new(data:, account:)
          subject2.process
          expect(LedgerItem.where(source: subject.tx).count).to eq 5
          li = LedgerItem.where(source: subject.tx).order(:id).last
          expect(li.credit_amount_in_cents).to eq 500_00
          expect(li.ending_balance_in_cents).to eq 500_00
        end
      end
    end

    describe 'the chain of a card transaction' do
      let(:goal) { create(:goal, account:) }

      before do
        goal.ledger_items.create!(
          source: create(:tran, account:),
          credit_amount_in_cents: 1000,
          ending_balance_in_cents: 1000
        )
      end

      it 'works' do
        expect(goal.reload.balance_in_cents).to eq 1000
        hold_data =
          data.merge(
            'amount' => '-1.00',
            'type' => 'hold',
            'id' => 'ttx_11gjz4x2d4gcj2'
          )
        up = described_class.new(data: hold_data, account:)
        tx = up.process

        # now associate the pending transaction with the goal
        expect(tx.reload.subaccount_id).to eq nil
        Transactions::SubaccountAdjuster
          .new(tx:, subaccount: goal)
          .apply(allow_credit: true)
        expect(goal.reload.balance_in_cents).to eq 900

        release_data =
          data.merge(
            'amount' => '1.00',
            'type' => 'hold_release',
            'id' => 'ttx_11gjz4x2d4gcj3'
          )
        up = described_class.new(data: release_data, account:)
        tx2 = up.process
        expect(tx2.id).to eq tx.id

        # dont unset the goal id on reverting
        expect(tx.reload.subaccount_id).to eq goal.id
        expect(goal.reload.balance_in_cents).to eq 1000

        clearance_data =
          data.merge(
            'amount' => '-1.20',
            'type' => 'withdrawal',
            'id' => 'ttx_11gjz4x2d4gcj4'
          )
        up = described_class.new(data: clearance_data, account:)
        tx3 = up.process
        expect(tx3.id).to eq tx.id

        expect(tx.reload.subaccount_id).to eq goal.id
        expect(goal.reload.balance_in_cents).to eq 880

        dispute_data =
          data.merge(
            'amount' => '1.20',
            'type' => 'deposit',
            'id' => 'ttx_11gjz4x2d4gcj5',
            'desc' => 'SPRI NG 000445264804995 - CHARGEBACK PROVISIONAL'
          )
        up = described_class.new(data: dispute_data, account:)
        tx4 = up.process
        expect(tx4.id).to_not eq tx.id
        expect(tx4.chargeback_type).to eq 'chargeback-provisional'
        expect(tx4.trace_id).to eq(
          data['trace_id'] + '-chargeback-provisional'
        )
      end

      it 'creates a Trace with the correct data and associations' do
        expect { subject.process }.to change(Trace, :count).by(1)
        expect(subject.tx.trace).to have_attributes(
          trace_id: data['trace_id'],
          tran: subject.tx,
          tran_events: [subject.tran_event]
        )
      end

      it 'reverts a transaction and unassociates the subaccount if the amount on the tx changes to more than the balance' do
        expect(goal.reload.balance_in_cents).to eq 1000
        hold_data =
          data.merge(
            'amount' => '-1.00',
            'type' => 'hold',
            'id' => 'ttx_11gjz4x2d4gcj2'
          )
        up = described_class.new(data: hold_data, account:)
        tx = up.process

        # card transactions arent applied directly to goals at this stage
        expect(tx.reload.subaccount_id).to eq nil
        Transactions::SubaccountAdjuster
          .new(tx:, subaccount: goal)
          .apply(allow_credit: true)
        expect(goal.reload.balance_in_cents).to eq 900

        release_data =
          data.merge(
            'amount' => '1.00',
            'type' => 'hold_release',
            'id' => 'ttx_11gjz4x2d4gcj3'
          )
        up = described_class.new(data: release_data, account:)
        tx2 = up.process
        expect(tx2.id).to eq tx.id

        # dont unset the goal id on reverting
        expect(tx.reload.subaccount_id).to eq goal.id
        expect(goal.reload.balance_in_cents).to eq 1000

        clearance_data =
          data.merge(
            'amount' => '-12.00',
            'type' => 'withdrawal',
            'id' => 'ttx_11gjz4x2d4gcj4'
          )
        up = described_class.new(data: clearance_data, account:)
        tx3 = up.process
        expect(tx3.id).to eq tx.id

        expect(tx.reload.subaccount_id).to eq goal.id
        expect(goal.reload.balance_in_cents).to eq 0
      end
    end

    it 'creates a TranEvent with the expected info' do
      expect { subject.process }.to change(TranEvent, :count).by(1)
      te = subject.tran_event
      expect(te.persisted?).to eq true
      expect(te).to have_attributes(
        account:,
        trace_id: data['trace_id'],
        account_balance_in_cents: 25_000,
        amount_in_cents: -2821,
        check_number: nil,
        date: Date.parse(data['date']),
        desc: data['desc'],
        extended_timestamp: Time.parse(data['extended_timestamp']),
        external_type: data['type'],
        fingerprint: data['fingerprint'],
        summary: data['summary'],
        ach_id: nil,
        billpay_payment_id: nil,
        book_id: nil,
        check_id: nil,
        wire_id: nil,
        type_source: nil,
        related_transfer_ids: []
      )
    end

    it 'returns an existing tranEvent transaction if theres already a tranEvent for the id' do
      tx = create(:tran, account:)
      existing =
        create(:tran_event, external_id: data['id'], tran: tx, account:)
      expect(subject.process).to eq tx
    end

    context 'hold' do
      let(:te) { build(:tran_event, :hold) }

      # it 'sets Tran timestamps as expected' do
      #   expect(subject.process).to have_attributes(
      #     class: Tran,
      #     posted_at: nil,
      #     charged_at: Time.parse(data['extended_timestamp'])
      #   )
      # end
    end

    context 'after a hold has already run' do
      let(:subject) do
        described_class.new(data: updated_data, account:)
      end

      before do
        @existing_tran =
          described_class.new(
            data: data.merge({ 'id' => 'abcHOLD' }),
            account:
          ).process
      end

      context 'hold_release' do
        let(:updated_data) do
          {
            'check_id' => nil,
            'type_source' => nil,
            'amount' => '28.21',
            'date' => '2021-09-01',
            'wire_id' => nil,
            'desc' => 'SPRI NG 000445264804995 - AUTHORIZATION REQUEST',
            'wire' => nil,
            'book_id' => nil,
            'type' => TranEvent::RELEASE_KEY,
            'incoming_wire' => nil,
            'summary' => nil,
            'balance' => '250.00',
            'billpay_payment_id' => nil,
            'id' => 'ttx_11gjz4x2d4gcj2',
            'trace_id' => '6a059092-77dd-4bc4-8aef-b83aa3734326',
            'extended_timestamp' => '2021-09-01T14:52:18Z',
            'ach_id' => nil,
            'fingerprint' => 'ttx_11gjz4x2d4gcj2',
            'check_number' => nil,
            'related_transfer_ids' => []
          }
        end

        it 'sets Tran timestamps as expected' do
          expect(subject.process).to have_attributes(
            class: Tran
            # posted_at: nil,
            # charged_at: Time.parse(data['extended_timestamp'])
          )
        end
      end

      context 'clearance' do
        let(:updated_data) do
          {
            'check_id' => nil,
            'type_source' => nil,
            'amount' => '-28.21',
            'date' => '2021-09-01',
            'wire_id' => nil,
            'desc' => 'SPRI NG 000445264804995 - AUTHORIZATION REQUEST',
            'wire' => nil,
            'book_id' => nil,
            'type' => 'withdrawal',
            'incoming_wire' => nil,
            'summary' => nil,
            'balance' => '250.00',
            'billpay_payment_id' => nil,
            'id' => 'ttx_11gjz4x2d4gcj2',
            'trace_id' => '6a059092-77dd-4bc4-8aef-b83aa3734326',
            'extended_timestamp' => '2021-09-01T14:52:18Z',
            'ach_id' => nil,
            'fingerprint' => 'ttx_11gjz4x2d4gcj2',
            'check_number' => nil,
            'related_transfer_ids' => []
          }
        end
      end
    end

    context 'when the goal adjuster is triggered' do
      let(:goal) { create(:goal, account:) }
      let!(:check_deposit) do
        create(
          :check_deposit,
          to: goal,
          account:,
          amount_in_cents: 22_500,
          tp_id: 'abc123',
          creator: account.users.first
        )
      end
      let(:base) do
        {
          'date' => '2021-09-01',
          'desc' => 'Deposit to account',
          'type' => 'deposit',
          'balance' => '250.00',
          'check_id' => 'abc123',
          'id' => 'ttx_11gjz4x2d4gcj2',
          'trace_id' => 'one-two-three-for-five-once-i-caught-a-fish-alive',
          'extended_timestamp' => '2021-09-01T14:52:18Z',
          'fingerprint' => 'ttx_11gjz4x2d4gcj2'
        }
      end

      let(:deposit) do
        h = base
        h['type'] = 'deposit'
        h['amount'] = '225.00'
        h['id'] = h['id'] + '-1'
        h
      end

      it 'follows the correct integration of data' do
        processor = described_class.new(data: deposit, account:)
        processor.process
        tx = processor.tx
        expect(processor.tran_event.persisted?).to eq true
        expect(processor.tran_event.tran_id).to eq tx.id
        expect(tx.pending).to eq false

        # expect(tx.goal_id).to eq goal.id
        expect(tx.amount_in_cents).to eq 22_500
        expect(tx.archived_at).to eq nil
        expect(tx.display_date).to eq Date.parse('2021-09-01')
      end
    end

    context 'integration for an immediate clear event that reverses' do
      let(:base) do
        {
          'date' => '2021-09-01',
          'desc' => 'Deposit to account',
          'type' => 'deposit',
          'balance' => '250.00',
          'id' => 'ttx_11gjz4x2d4gcj2',
          'trace_id' => 'one-two-three-for-five-once-i-caught-a-fish-alive',
          'extended_timestamp' => '2021-09-01T14:52:18Z',
          'fingerprint' => 'ttx_11gjz4x2d4gcj2'
        }
      end

      let(:deposit) do
        h = base
        h['type'] = 'deposit'
        h['amount'] = '225.00'
        h['id'] = h['id'] + '-1'
        h
      end

      let(:reversal) do
        h = base
        h['type'] = 'deposit'
        h['amount'] = '-225.00'
        h['id'] = h['id'] + '-1'
        h['extended_timestamp'] = '2021-09-02T14:52:18Z'
        h
      end

      # ideally this shouldnt happen, because reverses should have a separate
      # trace id
      # ignore above comment. there are cases where a withdrawal happens, then a deposit
      # and we never touch holds or any of that.
      it 'follows the correct integration of data' do
        processor = described_class.new(data: deposit, account:)
        processor.process
        tx = processor.tx
        expect(processor.tran_event.persisted?).to eq true
        expect(processor.tran_event.tran_id).to eq tx.id
        expect(tx.pending).to eq false
        expect(tx.amount_in_cents).to eq 22_500
        expect(tx.archived_at).to eq nil
        expect(tx.display_date).to eq Date.parse('2021-09-01')

        processor2 = described_class.new(data: reversal, account:)
        processor2.process
        expect(tx.id).to eq processor2.tx.id
        expect(processor2.tran_event.persisted?).to eq true
        expect(processor2.tran_event.tran_id).to eq tx.id
        expect(tx.reload.pending).to eq false
        expect(tx.amount_in_cents).to eq 0
        expect(tx.archived_at).to_not eq nil
        expect(tx.display_date).to eq Date.parse('2021-09-01')
      end
    end

    context 'integration for an immediate clear event with a trace id' do
      let(:base) do
        {
          'date' => '2021-09-01',
          'desc' => 'Deposit to account',
          'type' => 'deposit',
          'balance' => '250.00',
          'id' => 'ttx_11gjz4x2d4gcj2',
          'trace_id' => 'one-two-three-for-five-once-i-caught-a-fish-alive',
          'extended_timestamp' => '2021-09-01T14:52:18Z',
          'fingerprint' => 'ttx_11gjz4x2d4gcj2'
        }
      end

      let(:deposit_1) do
        h = base
        h['type'] = 'deposit'
        h['amount'] = '225.00'
        h['id'] = h['id'] + '-1'
        h
      end

      let(:deposit_2) do
        h = base
        h['type'] = 'deposit'
        h['amount'] = '5000.00'
        h['id'] = h['id'] + '-1'
        h['extended_timestamp'] = '2021-09-02T14:52:18Z'
        h
      end

      let(:deposit_3) do
        h = base
        h['type'] = 'deposit'
        h['amount'] = '100.00'
        h['id'] = h['id'] + '-1'
        h['extended_timestamp'] = '2021-09-05T14:52:18Z'
        h
      end

      it 'follows the correct integration of data' do
        processor = described_class.new(data: deposit_1, account:)
        processor.process
        tx = processor.tx
        expect(processor.tran_event.persisted?).to eq true
        expect(processor.tran_event.tran_id).to eq tx.id
        expect(tx.pending).to eq false
        expect(tx.amount_in_cents).to eq 22_500
        expect(tx.archived_at).to eq nil
        expect(tx.display_date).to eq Date.parse('2021-09-01')

        processor2 = described_class.new(data: deposit_2, account:)
        processor2.process
        expect(tx.id).to eq processor2.tx.id
        expect(processor2.tran_event.persisted?).to eq true
        expect(processor2.tran_event.tran_id).to eq tx.id
        expect(tx.reload.pending).to eq false
        expect(tx.amount_in_cents).to eq 522_500
        expect(tx.archived_at).to eq nil
        expect(tx.display_date).to eq Date.parse('2021-09-01')

        processor3 = described_class.new(data: deposit_3, account:)
        processor3.process
        expect(tx.id).to eq processor3.tx.id
        expect(processor3.tran_event.persisted?).to eq true
        expect(processor3.tran_event.tran_id).to eq tx.id
        expect(tx.reload.pending).to eq false
        expect(tx.amount_in_cents).to eq 532_500
        expect(tx.archived_at).to eq nil
        expect(tx.display_date).to eq Date.parse('2021-09-01')
      end
    end

    context 'integration for an incremental hold increase that eventually clears' do
      let(:base) do
        {
          'date' => '2021-09-01',
          'desc' => 'HOlIDAY INN 000445264804995 - AUTHORIZATION REQUEST',
          'type' => 'withdrawal',
          'balance' => '250.00',
          'id' => 'ttx_11gjz4x2d4gcj2',
          'trace_id' => 'one-two-three-for-five-once-i-caught-a-fish-alive',
          'extended_timestamp' => '2021-09-01T14:52:18Z',
          'fingerprint' => 'ttx_11gjz4x2d4gcj2'
        }
      end

      let(:hold_1) do
        h = base
        h['type'] = 'hold'
        h['amount'] = '-50.00'
        h['id'] = h['id'] + '-1'
        h
      end

      let(:hold_2) do
        h = base
        h['type'] = 'hold'
        h['amount'] = '-159.95'
        h['id'] = h['id'] + '-2'
        h
      end

      let(:partial_hold_release) do
        h = base
        h['type'] = 'hold_release'
        h['amount'] = '50.00'
        h['id'] = h['id'] + '-3'
        h
      end

      let(:remaining_hold_release) do
        h = base
        h['type'] = 'hold_release'
        h['amount'] = '159.95'
        h['id'] = h['id'] + '-4'
        h
      end

      let(:clearance) do
        h = base
        h['type'] = 'withdrawal'
        h['amount'] = '-159.95'
        h['id'] = h['id'] + '-5'
        h
      end

      it 'follows the correct integration of data' do
        processor = described_class.new(data: hold_1, account:)
        processor.process
        tx = processor.tx
        expect(processor.tran_event.persisted?).to eq true
        expect(processor.tran_event.tran_id).to eq tx.id
        expect(tx.pending).to eq true
        expect(tx.amount_in_cents).to eq(-5000)
        expect(tx.archived_at).to eq nil

        processor2 = described_class.new(data: hold_2, account:)
        processor2.process
        expect(tx.id).to eq processor2.tx.id
        expect(processor2.tran_event.persisted?).to eq true
        expect(processor2.tran_event.tran_id).to eq tx.id
        expect(tx.reload.pending).to eq true
        expect(tx.amount_in_cents).to eq(-209_95)
        expect(tx.archived_at).to eq nil

        processor3 =
          described_class.new(data: partial_hold_release, account:)
        processor3.process
        expect(tx.id).to eq processor3.tx.id
        expect(processor3.tran_event.persisted?).to eq true
        expect(processor3.tran_event.tran_id).to eq tx.id
        expect(tx.reload.pending).to eq true
        expect(tx.amount_in_cents).to eq(-159_95)
        expect(tx.archived_at).to eq nil

        processor4 =
          described_class.new(data: remaining_hold_release, account:)
        processor4.process
        expect(tx.id).to eq processor4.tx.id
        expect(processor4.tran_event.persisted?).to eq true
        expect(processor4.tran_event.tran_id).to eq tx.id
        expect(tx.reload.pending).to eq false
        expect(tx.amount_in_cents).to eq 0
        expect(tx.archived_at).to_not eq nil

        processor5 = described_class.new(data: clearance, account:)
        processor5.process
        expect(tx.id).to eq processor5.tx.id
        expect(processor5.tran_event.persisted?).to eq true
        expect(processor5.tran_event.tran_id).to eq tx.id
        expect(tx.reload.pending).to eq false
        expect(tx.amount_in_cents).to eq(-159_95)
        expect(tx.archived_at).to eq nil
      end
    end
  end
end
