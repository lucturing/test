require 'rails_helper'

RSpec.describe RecurringDeposits::Suggestions do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:partner) { user.partners.first }
  let!(:partner_account) { create :account, owners: [partner] }
  let(:include_paycheck_stream) { false }

  subject { described_class.new(account:, include_paycheck_stream:) }

  # Choosing a date that is not the first or last of the month/near a weekend/holiday/etc. to avoid schedule flapping
  before { Timecop.freeze(Date.parse('2023-08-28')) }
  after { Timecop.return }

  describe '#list' do
    it 'returns nothing with no qualifying transactions' do
      expect(subject.list).to eq []
    end

    context 'with deleted recurring transfers' do
      let(:recurring_transfer) do
        create(
          :recurring_transfer,
          to: account,
          deleted_at: 1.day.ago,
          frequency: :monthly,
          amount_in_cents: 100_00
        )
      end

      let!(:recurring_tx) do
        create(
          :tran,
          name: 'Recurring Transfer',
          recurring_transfer_frequency: :monthly,
          amount_in_cents: 100_00,
          account:,
          transfer:
            create(
              :transfer,
              transaction_appeared_at: Date.current,
              recurring_transfer:,
              to: account,
              from: create(:counterparty, creator: user)
            )
        )
      end

      it 'returns nothing' do
        expect(subject.list.map(&:to_h)).to eq []
      end
    end

    context 'with undeleted recurring transfers' do
      let(:recurring_transfer) do
        create(
          :recurring_transfer,
          to: account,
          frequency: :monthly,
          amount_in_cents: 100_00
        )
      end

      let!(:recurring_tx) do
        create(
          :tran,
          name: 'Recurring Transfer',
          recurring_transfer_frequency: :monthly,
          amount_in_cents: 100_00,
          account:,
          transfer:
            create(
              :transfer,
              transaction_appeared_at: Date.current,
              recurring_transfer:,
              to: account,
              from: create(:counterparty, creator: user)
            )
        )
      end

      it 'returns the item in the list' do
        expect(subject.list.map(&:to_h)).to eq(
          [
            {
              id: recurring_transfer.id,
              average_amount_in_cents: 100_00,
              frequency: 'monthly',
              first_date: recurring_tx.reload.occurred_at,
              next_predicted_date: recurring_transfer.schedule_calc.next_date,
              last_amount_in_cents: 100_00,
              merchant_name: recurring_transfer.from.name,
              last_date: recurring_tx.reload.occurred_at,
              date_editable: false,
              source_type: 'RecurringTransfer',
              flow: 'other_deposit',
              tx_count: nil,
              category: 'transfer'
            }
          ]
        )
      end

      context 'when a recurring transfer has already been automated against' do
        let!(:automation) do
          create(
            :automation,
            type: RecurringDeposit.name,
            account:,
            source: recurring_transfer
          )
        end

        it 'does not return recurring transfers matching that item in the list' do
          expect(subject.list).to eq []
        end
      end
    end

    context 'with an active automation targeting this account' do
      let(:automation) do
        create(
          :automation,
          type: RecurringDeposit.name,
          creator: partner,
          account: partner_account,
          source: create(:tran, account: partner_account)
        )
      end

      let!(:rule) { create(:automation_rule, automation:) }

      let!(:automation_disbursement) do
        create(
          :automation_disbursement,
          source: rule,
          target: account,
          amount_in_cents: 100_00
        )
      end

      it 'returns the item in the list' do
        expect(subject.list.map(&:to_h)).to eq(
          [
            {
              id: automation_disbursement.id,
              average_amount_in_cents: 100_00,
              frequency: automation.frequency,
              first_date: nil,
              next_predicted_date: automation.schedule_calc.next_date,
              last_amount_in_cents: 100_00,
              merchant_name:
                "#{partner.first_name.possessive} automation to Team #{account.team.name}",
              last_date: nil,
              date_editable: false,
              source_type: 'AutomationDisbursement',
              flow: 'other_deposit',
              tx_count: nil,
              category: 'transfer'
            }
          ]
        )
      end
    end

    context 'with a deleted automation targeting this account' do
      let(:automation) do
        create(
          :automation,
          type: RecurringDeposit.name,
          creator: partner,
          account: partner_account,
          source: create(:tran, account: partner_account),
          deleted_at: 1.day.ago
        )
      end

      let!(:rule) { create(:automation_rule, automation:) }

      let!(:automation_disbursement) do
        create(
          :automation_disbursement,
          source: rule,
          target: account,
          amount_in_cents: 100_00
        )
      end

      it 'returns nothing' do
        expect(subject.list.map(&:to_h)).to eq []
      end
    end

    context 'with mobile check deposits' do
      let!(:mobile_check_deposit) { create(:tran, :mrdc, account:) }

      it 'returns nothing' do
        expect(subject.list.map(&:to_h)).to eq []
      end
    end

    context 'with non-ODFI recurring items' do
      let!(:non_odfi_recurring_items) do
        Timecop.freeze(Time.current.beginning_of_minute) do
          [
            {
              amount_in_cents: 100_00,
              name: 'Cash App',
              occurred_at: 1.day.ago
            },
            {
              amount_in_cents: 90_00,
              name: 'Cash App',
              occurred_at: 1.month.ago
            },
            {
              amount_in_cents: 50_00,
              name: 'Square Cash',
              occurred_at: Date.current
            },
            {
              amount_in_cents: 50_00,
              name: 'Square Cash',
              occurred_at: 1.week.ago
            },
            {
              amount_in_cents: 50_00,
              name: 'Square Cash',
              occurred_at: 2.weeks.ago
            },
            {
              amount_in_cents: 50_00,
              name: 'Square Cash',
              occurred_at: 3.weeks.ago
            }
          ].map do |data|
            create(
              :tran,
              account:,
              amount_in_cents: data[:amount_in_cents],
              name: data[:name],
              occurred_at: data[:occurred_at]
            )
          end
        end
      end

      it 'returns the item in the list' do
        expect(subject.list.count).to eq(2)
        expect(subject.list.map(&:to_h)).to eq(
          [
            {
              id: non_odfi_recurring_items.first.id,
              average_amount_in_cents: 95_00,
              frequency: 'monthly',
              first_date: non_odfi_recurring_items.second.occurred_at,
              next_predicted_date: 1.day.ago.to_date + 1.month,
              last_amount_in_cents: 100_00,
              merchant_name: non_odfi_recurring_items.first.name,
              last_date: non_odfi_recurring_items.first.occurred_at,
              date_editable: true,
              source_type: 'Tran',
              flow: 'other_deposit',
              tx_count: 2,
              category: 'other expense'
            },
            {
              id: non_odfi_recurring_items.third.id,
              average_amount_in_cents: 50_00,
              frequency: 'weekly',
              first_date: non_odfi_recurring_items.last.occurred_at,
              next_predicted_date: Date.current + 1.week,
              last_amount_in_cents: 50_00,
              merchant_name: non_odfi_recurring_items.third.name,
              last_date: non_odfi_recurring_items.third.occurred_at,
              date_editable: true,
              source_type: 'Tran',
              flow: 'other_deposit',
              tx_count: 4,
              category: 'other expense'
            }
          ]
        )
      end

      context 'when a transaction has already been automated against' do
        let(:other_tx) do
          create(
            :tran,
            account:,
            amount_in_cents: 50_00,
            name: 'Square Cash',
            occurred_at: 4.weeks.ago
          )
        end

        let!(:automation) do
          create(
            :automation,
            type: RecurringDeposit.name,
            account:,
            source: other_tx
          )
        end

        it 'does not return TXes matching that item in the list' do
          expect(subject.list.count).to eq(1)
          expect(subject.list.map(&:to_h)).to eq(
            [
              {
                id: non_odfi_recurring_items.first.id,
                average_amount_in_cents: 95_00,
                frequency: 'monthly',
                first_date: non_odfi_recurring_items.second.reload.occurred_at,
                next_predicted_date: 1.day.ago.to_date + 1.month,
                last_amount_in_cents: 100_00,
                merchant_name: non_odfi_recurring_items.first.name,
                last_date: non_odfi_recurring_items.first.reload.occurred_at,
                date_editable: true,
                source_type: 'Tran',
                tx_count: 2,
                flow: 'other_deposit',
                category: 'other expense'
              }
            ]
          )
        end
      end
    end

    context 'with paycheck streams' do
      let(:include_paycheck_stream) { true }
      context 'with no transactions yet and only one incoming ACH datum' do
        let(:last_payday) { 1.day.ago }
        let(:paycheck_stream) do
          create :paycheck_stream,
                 account:,
                 name: user.name,
                 company_name: 'Flounder Inc',
                 company_desc: 'Flounder Inc',
                 company_external_id: '12345',
                 frequency: 'every_other_week',
                 day_one: last_payday.wday + 1,
                 first_occurrence_at: last_payday - 2.weeks,
                 last_occurrence_at: last_payday
        end
        let!(:incoming_ach_data) do
          create_list :incoming_ach_datum, 1,
                      effective_date: last_payday,
                      paycheck_stream:,
                      account:
        end
        it 'returns the item in the list' do
          expect(subject.list.map(&:to_h)).to eq(
            [
              {
                id: paycheck_stream.id,
                average_amount_in_cents: paycheck_stream.average_amount_in_cents,
                frequency: 'every_other_week',
                first_date: paycheck_stream.first_occurrence_at,
                next_predicted_date: paycheck_stream.next_occurrence_at,
                last_amount_in_cents: paycheck_stream.latest_amount_in_cents,
                merchant_name: paycheck_stream.suggested_automation_name,
                last_date: paycheck_stream.last_occurrence_at,
                date_editable: false,
                source_type: 'PaycheckStream',
                tx_count: 0,
                flow: 'paycheck',
                category: 'paycheck'

              }
            ]
          )
        end
      end
    end
  end
end
