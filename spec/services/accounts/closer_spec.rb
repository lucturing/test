require 'rails_helper'
include GraphQL::TestHelpers

RSpec.describe Accounts::Closer, :include_vault_client do
  let!(:system_account) { create(:system_account_admin) }
  let!(:account) { create(:account, close_requested_at: nil, closed_at: nil) }
  let(:user) { account.users.first }

  let(:closure_reason) { 'bibbity boppity give me the zoppity' }
  let(:initiated_by) { 'user requested' }

  let(:mark_pending_closure) do
    subject.mark_pending_closure(
      closure_reason: closure_reason,
      initiated_by: initiated_by
    )
  end

  let(:subject) { described_class.new(account: account, by: system_account) }

  let(:now) { Time.current.beginning_of_minute }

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
      account: account,
      due_date: Date.current + 1.day,
      creator: user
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

  before do
    allow_any_instance_of(CxEmail).to receive(:deliver).and_return true
    allow(account).to receive(:tp_data).and_return OpenStruct.new(
                                   account_number: '01234',
                                   routing_number: '12345',
                                   available_balance: '0.00',
                                   current_balance: '0.00'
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
      allow(account).to receive(:updated_balance_data).and_return(
        OpenStruct.new(available_balance: 10_000, current_balance: 10_000)
      )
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

    it 'updates the account and cancels any outstanding xfers, bills, recurring xfers, bill payments' do
      Timecop.freeze(now) do
        expect(subject.account).to receive_message_chain(
          :vault_client,
          :account_api,
          :request_close
        ).and_return true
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

    context 'mailers' do
      it 'sends the account closure email only for a user requested closure' do
        expect(subject.account).to receive_message_chain(
          :vault_client,
          :account_api,
          :request_close
        ).and_return true
        account.users.map do |user|
          expect(AccountMailer).to receive(:close_account).with(
            user: user,
            account: account
          ).and_return double(deliver: true)
          expect(AccountMailer).to_not receive(:charge_off)
        end
        described_class
          .new(account: account, by: user)
          .mark_pending_closure(
            closure_reason: 'frog',
            initiated_by: 'user requested'
          )
      end

      it 'sends the charge off mailer' do
        expect(subject.account).to receive_message_chain(
          :vault_client,
          :account_api,
          :request_close
        ).and_return true
        Timecop.freeze do
          account.users.map do |user|
            expect(AccountMailer).to receive(:charge_off).with(
              user: user,
              possible_close_date: Date.current
            ).and_return double(deliver: true)
            expect(AccountMailer).to_not receive(:close_account)
          end
          described_class
            .new(account: account, by: system_account)
            .mark_pending_closure(
              closure_reason: 'frawd',
              initiated_by: 'charge off',
              possible_close_date: Date.current
            )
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
