require 'rails_helper'

RSpec.describe BillReservePresenter do
  let(:user) { create :user, :with_account }
  let!(:account) do
    user.accounts.first.tap { |a| a.update!(bill_reserve_window_days: 14) }
  end

  before do
    allow(Accounts::BalancePresenter).to receive(:new) do
      instance_double(
        'Accounts::BalancePresenter',
        present:
          OpenStruct.new(
            smart_reserve_balance: 600,
            smart_reserve_target: 600,
            manual_reserve_balance: 400,
            manual_reserve_target: 1400,
            bill_reserve_balance: 1000,
            bill_reserve_target_balance: 2000
          )
      )
    end
  end

  describe '#present' do
    let(:result) { described_class.new(user: user, account: account).present }

    describe 'total reserve & target' do
      it 'delegates to the account' do
        expect(result.total_reserve_balance_in_cents).to eq 1000
        expect(result.total_reserve_target_in_cents).to eq 2000
      end
    end

    describe 'schedule' do
      context 'user has no bills' do
        it 'presents an empty array' do
          expect(result.schedule).to eq []
        end
      end

      context 'user has bills, but none in window' do
        let!(:monthly_bill) do
          create :bill,
                 creator: user,
                 frequency: :monthly,
                 starts_on: 1.month.from_now,
                 day_one: Date.current.mday,
                 emoji: '🍐'
        end

        let!(:weekly_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: 3.weeks.from_now,
                 day_one: 3.weeks.from_now.wday,
                 emoji: '🤖'
        end

        let!(:deleted_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 deleted_at: Time.current,
                 starts_on: 4.weeks.from_now,
                 day_one: Date.current.mday,
                 emoji: '⭐️'
        end

        it 'presents the schedule for all active bills' do
          expected = [
            *monthly_bill.schedule.map do |date|
              { due_date: date, emoji: '🍐' }
            end,
            *weekly_bill.schedule.map { |date| { due_date: date, emoji: '🤖' } }
          ]

          expect(result.schedule).to match_array expected
        end
      end

      context 'user has bills w/payments in window' do
        let!(:monthly_bill) do
          create :bill,
                 creator: user,
                 frequency: :monthly,
                 starts_on: 1.day.ago,
                 day_one: Date.current.mday,
                 emoji: '🍐'
        end

        let!(:weekly_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: 1.day.ago,
                 day_one: 3.weeks.from_now.wday,
                 emoji: '🤖'
        end

        let!(:deleted_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 deleted_at: Time.current,
                 starts_on: 1.day.ago,
                 day_one: Date.current.mday,
                 emoji: '⭐️'
        end
        it 'presents the schedule for all active bills' do
          expected = [
            *monthly_bill.schedule.map do |date|
              { due_date: date, emoji: '🍐' }
            end,
            *weekly_bill.schedule.map { |date| { due_date: date, emoji: '🤖' } }
          ]

          expect(result.schedule).to match_array expected
        end
      end
    end

    describe 'smart & flex reserves' do
      context 'user has no bills' do
        it 'presents balance & empty results for both' do
          expect(result.smart_reserve.to_h).to eq(
            reserve_balance_in_cents: 600,
            reserve_target_in_cents: 600,
            upcoming_bill_payments: []
          )
          expect(result.flex_reserve.to_h).to eq(
            reserve_balance_in_cents: 400,
            reserve_target_in_cents: 1400,
            upcoming_bill_payments: []
          )
        end
      end

      context 'user has bills, but none in window' do
        it 'presents empty results for smart, all for flex' do
          expect(result.smart_reserve.to_h).to eq(
            reserve_balance_in_cents: 600,
            reserve_target_in_cents: 600,
            upcoming_bill_payments: []
          )
          expect(result.flex_reserve.to_h).to eq(
            reserve_balance_in_cents: 400,
            reserve_target_in_cents: 1400,
            upcoming_bill_payments: []
          )
        end
      end

      context 'user has bills w/payments in window' do
        let!(:monthly_bill) do
          create :bill,
                 reserve_mode: 'manual',
                 creator: user,
                 frequency: :monthly,
                 starts_on: 1.day.ago,
                 day_one: 1.day.from_now.mday,
                 emoji: '🍐'
        end

        let!(:weekly_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: 1.day.ago,
                 day_one: 1.day.from_now.wday,
                 emoji: '🤖'
        end

        it 'presents results for both' do
          expect(result.smart_reserve).to have_attributes(
            reserve_balance_in_cents: 600,
            reserve_target_in_cents: 600,
            upcoming_bill_payments:
              a_collection_containing_exactly(
                *weekly_bill.bill_payments.first(3)
              )
          )
          expect(result.flex_reserve).to have_attributes(
            reserve_balance_in_cents: 400,
            reserve_target_in_cents: 1400,
            upcoming_bill_payments:
              a_collection_containing_exactly(monthly_bill.bill_payments.first)
          )
        end
      end
    end
  end
end
