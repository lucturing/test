require 'rails_helper'

RSpec.describe Accounts::Closer do
  let!(:system_account) { create(:system_account_admin) }
  let!(:account) { create(:account, bank_client: 'fbo') }
  let(:user) { account.users.first }
  let(:subject) { described_class.new(account: account, by: system_account) }

  let(:mark_pending_closure) do
    subject.mark_pending_closure(
      closure_reason: 'bibbity boppity give me the zoppity',
      initiated_by: 'zeta'
    )
  end

  let!(:pending_transfer) do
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

  describe '#new' do
    it 'requires an account argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#mark_pending_closure' do
    it 'requires a closure reason' do
      expect { subject.mark_pending_closure }.to raise_error ArgumentError
      expect { mark_pending_closure.to_not raise_error }
    end

    it 'exits gracefully if the account is already marked pending' do
      account.update(close_requested_at: 1.days.ago)
      expect(mark_pending_closure).to eq true
    end

    it 'cancels any pending transfers, bills, recurring transfers' do
      mark_pending_closure
    end
  end
end
