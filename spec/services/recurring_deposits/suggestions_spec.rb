require 'rails_helper'

RSpec.describe RecurringDeposits::Suggestions do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  subject { described_class.new(account: account) }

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
          account: account,
          transfer:
            create(
              :transfer,
              transaction_appeared_at: Date.current,
              recurring_transfer: recurring_transfer,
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
          account: account,
          transfer:
            create(
              :transfer,
              transaction_appeared_at: Date.current,
              recurring_transfer: recurring_transfer,
              to: account,
              from: create(:counterparty, creator: user)
            )
        )
      end

      it 'returns the item in the list' do
        expect(subject.list.map(&:to_h)).to eq(
          [
            {
              id: recurring_tx.id,
              average_amount_in_cents: 100_00,
              frequency: 'monthly',
              first_date: recurring_tx.bank_timestamp,
              next_predicted_date: recurring_transfer.schedule_calc.next_date,
              last_amount_in_cents: 100_00,
              name: recurring_tx.name,
              last_date: recurring_tx.bank_timestamp,
              date_editable: false
            }
          ]
        )
      end
    end

    context 'with mobile check deposits' do
      let!(:mobile_check_deposit) { create(:tran, :mrdc, account: account) }

      it 'returns nothing' do
        expect(subject.list.map(&:to_h)).to eq []
      end
    end

    context 'with non-ODFI recurring items' do
      let!(:non_odfi_recurring_items) do
        [
          {
            amount_in_cents: 100_00,
            name: 'Cash App',
            bank_timestamp: 1.day.ago
          },
          {
            amount_in_cents: 90_00,
            name: 'Cash App',
            bank_timestamp: 1.month.ago
          },
          {
            amount_in_cents: 50_00,
            name: 'Square Cash',
            bank_timestamp: Date.current
          },
          {
            amount_in_cents: 50_00,
            name: 'Square Cash',
            bank_timestamp: 1.week.ago
          },
          {
            amount_in_cents: 50_00,
            name: 'Square Cash',
            bank_timestamp: 2.weeks.ago
          },
          {
            amount_in_cents: 50_00,
            name: 'Square Cash',
            bank_timestamp: 3.weeks.ago
          }
        ].map do |data|
          create(
            :tran,
            account: account,
            amount_in_cents: data[:amount_in_cents],
            name: data[:name],
            bank_timestamp: data[:bank_timestamp]
          )
        end
      end

      it 'returns the item in the list' do
        expect(subject.list.map(&:to_h)).to eq(
          [
            {
              id: non_odfi_recurring_items.first.id,
              average_amount_in_cents: 95_00,
              frequency: 'monthly',
              first_date: non_odfi_recurring_items.second.bank_timestamp,
              next_predicted_date: 1.day.ago.to_date + 1.month,
              last_amount_in_cents: 100_00,
              name: non_odfi_recurring_items.first.name,
              last_date: non_odfi_recurring_items.first.bank_timestamp,
              date_editable: true
            },
            {
              id: non_odfi_recurring_items.third.id,
              average_amount_in_cents: 50_00,
              frequency: 'weekly',
              first_date: non_odfi_recurring_items.last.bank_timestamp,
              next_predicted_date: Date.current + 1.week,
              last_amount_in_cents: 50_00,
              name: non_odfi_recurring_items.third.name,
              last_date: non_odfi_recurring_items.third.bank_timestamp,
              date_editable: true
            }
          ]
        )
      end
    end
  end
end
