require 'rails_helper'

RSpec.describe Accounts::Closer do
  let!(:system_account) { create(:system_account_admin) }
  let!(:account) do
    create(
      :account,
      bank_client: 'miser',
      close_requested_at: nil,
      closed_at: nil
    )
  end
  let(:user) { account.users.first }
  let(:subject) { described_class.new(account: account, by: system_account) }

  let(:closure_reason) { 'bibbity boppity give me the zoppity' }
  let(:initiated_by) { 'zeta' }

  let(:mark_pending_closure) do
    subject.mark_pending_closure(
      closure_reason: closure_reason,
      initiated_by: initiated_by
    )
  end

  let(:now) { Time.current.beginning_of_minute }

  let(:bcp) do
    create(
      :bill_counterparty,
      account: account,
      creator: user,
      payment_method: 'check',
      street_address_1: '10 Something St',
      tp_id: 'bcp_123'
    )
  end

  let!(:xfer) do
    create(
      :transfer,
      creator: user,
      account: account,
      amount_in_cents: 10_000,
      from: account,
      to: create(:counterparty, creator: user),
      process_on: Date.current,
      processed_at: nil,
      tp_id: nil
    )
  end

  let!(:recurring_xfer) do
    create(
      :recurring_transfer,
      creator: user,
      account: account,
      amount_in_cents: 15_000,
      from: account,
      to: create(:counterparty, creator: user),
      frequency: 'monthly'
    )
  end

  let!(:payment) do
    create(
      :bill_payment,
      bill_id: nil,
      send_date: Date.current,
      account: account,
      from: account,
      creator: user,
      due_date: 2.days.from_now,
      bill_counterparty: bcp
    )
  end

  let!(:bill) do
    create(
      :bill,
      creator: user,
      account: account,
      frequency: 'monthly',
      day_one: 5,
      amount_in_cents: 12_345,
      source: create(:account),
      starts_on: Date.current
    )
  end

  describe '#new' do
    it 'requires an account argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#mark_pending_closure' do
    before do
      allow_any_instance_of(::Account).to receive(
        :account_number
      ).and_return '01234'
      allow_any_instance_of(::Account).to receive(
        :routing_number
      ).and_return '56789'
    end

    it 'requires a closure reason' do
      expect { subject.mark_pending_closure }.to raise_error ArgumentError
      expect { mark_pending_closure.to_not raise_error }
    end

    it 'exits gracefully if the account is already marked pending' do
      account.update(close_requested_at: 1.days.ago)
      expect(mark_pending_closure).to eq true
    end

    it 'updates the account accordingly' do
      Timecop.freeze(now) do
        expect(account.vault_client.account_api).to receive(:request_close)
          .with(id: account.tp_id).and_return true
        mark_pending_closure
        expect(account).to have_attributes(
          close_requester: system_account,
          close_requested_at: now,
          closure_reason: closure_reason,
          closure_initiated_by: initiated_by
        )
        expect(xfer.reload.status).to eq 'hold'
      end
    end

    context 'with an fbo account' do
      before do
        allow_any_instance_of(CxEmail).to receive(:deliver).and_return true
        allow(account).to receive(:tp_data).and_return OpenStruct.new(
                                       account_number: '01234',
                                       routing_number: '12345',
                                       available_balance: '0.00',
                                       current_balance: '0.00'
                                     )
      end

      it 'updates the account and cancels any outstanding xfers, bills, recurring xfers, bill payments' do
        account.update(bank_client: 'fbo')
        Timecop.freeze(now) do
          mark_pending_closure
          expect(account).to have_attributes(
            close_requester: system_account,
            close_requested_at: now,
            closure_reason: closure_reason,
            closure_initiated_by: initiated_by
          )
          canceled_xfer = xfer.reload
          expect(canceled_xfer.status).to eq 'canceled'
          expect(canceled_xfer.canceled_at).to eq now
          expect(recurring_xfer.reload.deleted_at).to eq now
          expect(payment.reload.canceled_at).to eq now
          expect(bill.reload.deleted_at).to eq now
        end
      end
    end
  end

  describe '#mark_closed' do
    it 'marks account closed and cancels any outstanding xfers, bills, recurring xfers, bill payments' do
      Timecop.freeze(now) do
        subject.mark_closed
        canceled_xfer = xfer.reload
        expect(canceled_xfer.status).to eq 'canceled'
        expect(canceled_xfer.canceled_at).to eq now
        expect(recurring_xfer.reload.deleted_at).to eq now
        expect(payment.reload.canceled_at).to eq now
        expect(bill.reload.deleted_at).to eq now

        expect(account.closed_at).to eq now
        expect(account.closer).to eq system_account
      end
    end
  end
end
