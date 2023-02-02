require 'rails_helper'

RSpec.describe BillReservePresenter do
  let(:user) { create :user, :with_account }
  let!(:account) do
    user
      .accounts
      .first
      .tap do |a|
        a.update!(bill_reserve_window_days: Date.current.end_of_month.day + 1)
      end
  end
  let(:schedule_status_for) do
    ->(bill, date) do
      bill.bill_payments.find_by(due_date: date)&.status || 'not_yet_created'
    end
  end
  let(:app_version) { '4.3.2' }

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

    # weekends mess up all my math
    Timecop.freeze(Date.current.beginning_of_week)
  end

  after { Timecop.return }

  describe '#present' do
    let(:result) do
      described_class.new(account: account, app_version: app_version).present
    end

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
              {
                bill_id: monthly_bill.id,
                due_date: date,
                emoji: '🍐',
                status: schedule_status_for[monthly_bill, date]
              }
            end,
            *weekly_bill.schedule.map do |date|
              {
                bill_id: weekly_bill.id,
                due_date: date,
                emoji: '🤖',
                status: schedule_status_for[weekly_bill, date]
              }
            end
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
              {
                bill_id: monthly_bill.id,
                due_date: date,
                emoji: '🍐',
                status: schedule_status_for[monthly_bill, date]
              }
            end,
            *weekly_bill.schedule.map do |date|
              {
                bill_id: weekly_bill.id,
                due_date: date,
                emoji: '🤖',
                status: schedule_status_for[weekly_bill, date]
              }
            end
          ]
          expect(result.schedule).to match_array expected
        end

        context 'past bill payments also exist' do
          let!(:old_bp) do
            create :bill_payment,
                   :paid,
                   bill: monthly_bill,
                   due_date: 4.days.ago.to_date
          end

          before { monthly_bill.reload }

          it 'includes bills from before reserve window start (today)' do
            expect(result.schedule).to include(
              {
                bill_id: monthly_bill.id,
                due_date: 4.days.ago.to_date.iso8601,
                emoji: monthly_bill.emoji,
                status: 'completed'
              }
            )
          end

          context 'insufficient app version' do
            let(:app_version) { '4.3.1' }

            it 'does not include bills from before reserve window start (today)' do
              expect(result.schedule).to_not(
                include(
                  {
                    bill_id: monthly_bill.id,
                    due_date: 4.days.ago.to_date.iso8601,
                    emoji: monthly_bill.emoji,
                    status: 'completed'
                  }
                )
              )
            end
          end
        end
      end
    end

    describe 'smart & flex reserves' do
      context 'user has no bills' do
        it 'presents balance & empty results for both' do
          expect(result.smart_reserve.to_h).to eq(
            reserve_balance_in_cents: 600,
            reserve_target_in_cents: 600,
            upcoming_bills: []
          )
          expect(result.flex_reserve.to_h).to eq(
            reserve_balance_in_cents: 400,
            reserve_target_in_cents: 1400,
            upcoming_bills: []
          )
        end
      end

      context 'user has bills, but none in window' do
        it 'presents empty results for smart, all for flex' do
          expect(result.smart_reserve.to_h).to eq(
            reserve_balance_in_cents: 600,
            reserve_target_in_cents: 600,
            upcoming_bills: []
          )
          expect(result.flex_reserve.to_h).to eq(
            reserve_balance_in_cents: 400,
            reserve_target_in_cents: 1400,
            upcoming_bills: []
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
                 emoji: '1️⃣'
        end

        let!(:second_smart_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: 1.day.ago,
                 day_one: 2.days.from_now.wday,
                 emoji: '2️⃣'
        end

        let!(:third_smart_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: 1.day.ago,
                 day_one: 3.days.from_now.wday,
                 emoji: '3️⃣'
        end

        let!(:fourth_smart_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: 1.week.from_now,
                 day_one: 1.week.from_now.wday,
                 emoji: '4️⃣'
        end

        it 'presents results for both', :aggregate_errors do
          expect(result.smart_reserve).to have_attributes(
            reserve_balance_in_cents: 600,
            reserve_target_in_cents: 600
          )
          expect(result.smart_reserve.upcoming_bills).to contain_exactly(
            weekly_bill,
            second_smart_bill,
            third_smart_bill,
            fourth_smart_bill
          )
          expect(result.flex_reserve).to have_attributes(
            reserve_balance_in_cents: 400,
            reserve_target_in_cents: 1400,
            upcoming_bills: a_collection_containing_exactly(monthly_bill)
          )
        end

        context 'bill payments are skipped' do
          before do
            monthly_bill.bill_payments.next_in_window.mark_skipped(
              skipped_by: user
            )
          end

          it 'removes the bill from upcoming', :aggregate_errors do
            expect(result.flex_reserve.upcoming_bills).to be_empty
          end
        end

        context 'bill payments are paid' do
          before do
            monthly_bill.bill_payments.next_in_window.update(
              transaction_appeared_at: Time.current
            )
          end

          it 'removes the bill from upcoming', :aggregate_errors do
            expect(result.flex_reserve.upcoming_bills).to be_empty
          end
        end
      end
    end
  end
end
