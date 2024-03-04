# == Schema Information
#
# Table name: pending_disbursements
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  error_message   :string
#  process_on      :date             not null
#  processed_at    :datetime
#  source_type     :string           not null
#  target_type     :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  source_id       :integer          not null
#  target_id       :integer          not null
#  tran_id         :integer          not null
#  transfer_id     :integer
#
# Indexes
#
#  index_pending_disbursements_on_process_on                 (process_on)
#  index_pending_disbursements_on_processed_at               (processed_at)
#  index_pending_disbursements_on_source_id_and_source_type  (source_id,source_type)
#  index_pending_disbursements_on_target_type_and_target_id  (target_type,target_id)
#  index_pending_disbursements_on_tran_id                    (tran_id)
#  index_pending_disbursements_on_transfer_id                (transfer_id)
#  pending_disb_tran_target_uniq                             (tran_id,target_type,target_id) UNIQUE
#
require 'rails_helper'

RSpec.describe PendingDisbursement, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let(:transfer) do
    create(
      :transfer,
      from: goal,
      to: create(:counterparty, creator: user),
      amount_in_cents: 10_000,
      creator: user,
      process_on: 3.days.ago,
      completion_estimate: Date.current
    )
  end
  let(:tx) { create(:tran, account: account, amount_in_cents: 10_000) }
  let!(:pd) do
    create(
      :pending_disbursement,
      source: transfer,
      target: goal,
      amount_in_cents: 10_000,
      tran: tx,
      process_on: transfer.completion_estimate
    )
  end

  describe '.enqueue_eligible_disbursements' do
    it 'enqueues a job for eligible objects' do
      pd.update(process_on: Date.current)
      expect(PendingDisbursements::ApplyJob).to receive(:perform_later).with(
        target_id: goal.id
      )
      PendingDisbursement.enqueue_eligible_disbursements
    end
  end

  describe '#process' do
    context 'transfer is not `sent`' do
      it 'does nothing' do
        transfer.update(status: 'error')
        expect { pd.process }.to_not change(goal.ledger_items, :count)
        expect(pd.processed_at).to_not eq nil
      end
    end

    context 'transfer is `sent`' do
      before { transfer.update(status: 'sent') }

      it 'does nothing if the target isnt for a valid subaccount type' do
        pd.update(target: account)
        expect { pd.process }.to_not change(goal.ledger_items, :count)
        expect(pd.processed_at).to_not eq nil
      end

      it 'does nothing if the goal is archived' do
        goal.update(archived_at: Time.now.utc)
        expect { pd.process }.to_not change(goal.ledger_items, :count)
        expect(pd.processed_at).to_not eq nil
      end

      context 'credit' do
        it 'applies a credit to the goal' do
          expect(goal.balance_in_cents).to eq 0
          expect { pd.process }.to change(goal.ledger_items, :count).by(1)
          expect(goal.reload.balance_in_cents).to eq 10_000
          expect(pd.processed_at).to_not eq nil
          expect(pd.error_message).to eq nil
        end

        context 'from a check deposit' do
          let!(:check_deposit) do
            create(
              :check_deposit,
              to: goal,
              creator: user,
              amount_in_cents: 1234,
              memo: 'hi',
              submitted_at: Time.current,
              account: account,
              status: 'sent'
            )
          end

          let!(:pd) do
            create(
              :pending_disbursement,
              source: check_deposit,
              target: goal,
              amount_in_cents: 10_000,
              tran: tx,
              process_on: Date.current
            )
          end

          it 'applies a credit to the goal' do
            expect(goal.balance_in_cents).to eq 0
            expect { pd.process }.to change(goal.ledger_items, :count).by(1)
            expect(goal.reload.balance_in_cents).to eq 10_000
            expect(pd.processed_at).to_not eq nil
            expect(pd.error_message).to eq nil
          end
        end
      end

      context 'debit' do
        before { pd.update(amount_in_cents: -10_000) }

        it 'applies a debit to the goal with enough funds' do
          goal.ledger_items.create!(
            ending_balance_in_cents: 12_000,
            source: create(:tran, account: account, amount_in_cents: 12_000),
            credit_amount_in_cents: 12_000,
            debit_amount_in_cents: 0
          )

          expect(goal.balance_in_cents).to eq 12_000
          expect { pd.process }.to change(goal.ledger_items, :count).by(1)
          expect(goal.reload.balance_in_cents).to eq 2000
          expect(pd.processed_at).to_not eq nil
        end

        it 'rejects a debit to the goal without enough funds' do
          goal.ledger_items.create!(
            ending_balance_in_cents: 6_000,
            source: create(:tran, account: account, amount_in_cents: 6_000),
            credit_amount_in_cents: 6_000,
            debit_amount_in_cents: 0
          )
          expect(goal.balance_in_cents).to eq 6_000
          expect { pd.process }.to change(goal.ledger_items, :count).by(0)
          expect(goal.reload.balance_in_cents).to eq 6000
          expect(pd.processed_at).to_not eq nil
        end
      end
    end
  end
end
