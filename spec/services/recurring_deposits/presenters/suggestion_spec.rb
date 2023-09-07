require 'rails_helper'

RSpec.describe RecurringDeposits::Presenters::Suggestion do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:partner) { user.partners.first }
  let(:account) { user.accounts.first }
  let(:last_month) { 1.month.ago }

  describe '#to_h' do
    context 'when the suggestion is from an automation disbursement' do
      let(:automation_disbursement) do
        create(
          :automation_disbursement,
          source:
            create(
              :automation_rule,
              automation: create(:automation, creator: partner)
            ),
          target: account,
          amount_in_cents: 100_00
        )
      end

      subject do
        described_class.new(
          latest_tran: nil,
          source: automation_disbursement,
          average_amount_in_cents: 100_00,
          frequency: 'monthly',
          first_date: nil,
          next_predicted_date: Date.today + 1.month,
          date_editable: false
        )
      end

      it 'returns the right data' do
        expect(subject.to_h).to eq(
          id: automation_disbursement.id,
          average_amount_in_cents: 100_00,
          frequency: 'monthly',
          first_date: nil,
          next_predicted_date: Date.today + 1.month,
          last_amount_in_cents: automation_disbursement.amount_in_cents,
          merchant_name:
            "#{partner.first_name.possessive} automation to Team #{account.team.name}",
          last_date: nil,
          date_editable: false,
          source_type: 'AutomationDisbursement',
          tx_count: nil,
          category: 'transfer'
        )
      end
    end

    context 'when the suggestion is from a recurring transfer' do
      let(:recurring_transfer) do
        create(
          :recurring_transfer,
          to: account,
          from: create(:counterparty, :ach, creator: user, name: 'Bingo'),
          creator: user,
          amount_in_cents: 100_00,
          frequency: 'monthly'
        )
      end

      subject do
        described_class.new(
          latest_tran: nil,
          source: recurring_transfer,
          average_amount_in_cents: 100_00,
          frequency: 'monthly',
          first_date: nil,
          next_predicted_date: Date.today + 1.month,
          date_editable: false
        )
      end

      it 'returns the right data' do
        expect(subject.to_h).to eq(
          id: recurring_transfer.id,
          average_amount_in_cents: 100_00,
          frequency: 'monthly',
          first_date: nil,
          next_predicted_date: Date.today + 1.month,
          last_amount_in_cents: recurring_transfer.amount_in_cents,
          merchant_name: recurring_transfer.from.name,
          last_date: nil,
          date_editable: false,
          source_type: 'RecurringTransfer',
          tx_count: nil,
          category: 'transfer'
        )
      end
    end

    context 'when the suggestion is from a recurring transaction' do
      let(:tx) { create :tran, account: account }

      subject do
        described_class.new(
          latest_tran: tx,
          average_amount_in_cents: 100,
          frequency: 'monthly',
          first_date: last_month,
          next_predicted_date: Date.today + 1.month,
          date_editable: false
        )
      end

      it 'returns the right data' do
        expect(subject.to_h).to eq(
          id: tx.id,
          average_amount_in_cents: 100,
          frequency: 'monthly',
          first_date: last_month,
          next_predicted_date: Date.today + 1.month,
          last_amount_in_cents: tx.amount_in_cents,
          merchant_name: tx.name,
          last_date: tx.bank_timestamp,
          date_editable: false,
          source_type: 'Tran',
          tx_count: nil,
          category: 'other expense'
        )
      end
    end
  end
end
