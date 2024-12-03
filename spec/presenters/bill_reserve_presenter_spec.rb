require 'rails_helper'

RSpec.describe BillReservePresenter do
  let(:today) { Date.parse('01-01-2023') }
  let(:user) { create :user, :with_account }
  let!(:account) do
    user.accounts.first.tap { |a| a.update!(bill_reserve_window_days: 30) }
  end
  let(:schedule_status_for) do
    lambda do |bill, date|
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

    # Month changes and weekends all mess with the math
    Timecop.freeze(today)
  end

  after { Timecop.return }

  describe '#present' do
    let(:result) do
      described_class.new(
        account:,
        app_version:,
        include_paychecks: true
      ).present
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
                 starts_on: today + 1.month,
                 day_one: today.mday,
                 emoji: '🍐'
        end

        let!(:weekly_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: today + 3.weeks,
                 day_one: (today + 3.weeks).wday,
                 emoji: '🤖'
        end

        let!(:deleted_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 deleted_at: Time.current,
                 starts_on: today + 4.weeks,
                 day_one: today.mday,
                 emoji: '⭐️'
        end

        it 'presents the schedule for all active bills' do
          expected = [
            *monthly_bill.schedule.map do |date|
              {
                bill_id: monthly_bill.id,
                item_type: 'Bill',
                id: monthly_bill.id,
                due_date: date,
                emoji: '🍐',
                status: schedule_status_for[monthly_bill, date]
              }
            end,
            *weekly_bill.schedule.map do |date|
              {
                bill_id: weekly_bill.id,
                item_type: 'Bill',
                id: weekly_bill.id,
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
                 starts_on: today - 1.day,
                 day_one: today.mday,
                 emoji: '🍐'
        end

        let!(:weekly_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: today - 1.day,
                 day_one: (today + 3.weeks).wday,
                 emoji: '🤖'
        end

        let!(:deleted_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 deleted_at: Time.current,
                 starts_on: today - 1.day,
                 day_one: today.mday,
                 emoji: '⭐️'
        end
        it 'presents the schedule for all active bills' do
          expected = [
            *monthly_bill.schedule.map do |date|
              {
                bill_id: monthly_bill.id,
                item_type: 'Bill',
                id: monthly_bill.id,
                due_date: date,
                emoji: '🍐',
                status: schedule_status_for[monthly_bill, date]
              }
            end,
            *weekly_bill.schedule.map do |date|
              {
                bill_id: weekly_bill.id,
                item_type: 'Bill',
                id: weekly_bill.id,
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
                   due_date: (today - 4.days).to_date
          end

          before { monthly_bill.reload }

          it 'includes bills from before reserve window start (today)' do
            expect(result.schedule).to include(
              {
                bill_id: monthly_bill.id,
                item_type: 'Bill',
                id: monthly_bill.id,
                due_date: (today - 4.days).to_date.iso8601,
                emoji: monthly_bill.emoji,
                status: 'completed'
              }
            )
          end

          context 'user has non-archived paycheck streams' do
            let!(:paycheck_stream) do
              create :paycheck_stream,
                     account:,
                     archived_at: nil,
                     frequency: :weekly,
                     latest_amount_in_cents: 1000,
                     first_occurrence_at: today - 1.week
            end

            let!(:incoming_ach) do
              create :incoming_ach_datum,
                     account:,
                     amount_in_cents: 1000,
                     effective_date: today,
                     paycheck_stream:
            end
            it 'includes paycheck streams', :aggregate_failures do
              schedule = result.schedule
              expect(schedule.select do |s|
                       s[:item_type] == PaycheckStream.name
                     end).to_not be_empty
              expect(schedule).to include(
                {
                  item_type: PaycheckStream.name,
                  id: paycheck_stream.id,
                  due_date: today.to_date.iso8601,
                  emoji: '💰',
                  status: 'pending'
                },
                {
                  item_type: PaycheckStream.name,
                  id: paycheck_stream.id,
                  due_date: (today + 1.week).to_date.iso8601,
                  emoji: '💰',
                  status: 'not_yet_created'
                }
              )
            end
          end

          context 'user has active, undeleted automations' do
            let!(:automation) do
              create :automation,
                     :with_rules,
                     account:,
                     frequency: :monthly,
                     starts_on: today + 1.day,
                     day_one: today.day + 1
            end
            let!(:instance) do
              create :automation_instance,
                     automation:,
                     automation_rule: automation.automation_rules.first,
                     process_on: today + 1.day
            end

            it 'includes automations', :aggregate_failures do
              expect(result.schedule).to include(
                {
                  item_type: AutomationInstance.name,
                  id: automation.automation_instances.find_by(process_on: today + 1.day).id,
                  due_date: (today + 1.day).to_date.iso8601,
                  emoji: '🍆',
                  status: 'pending'
                },
                {
                  item_type: AutomationInstance.name,
                  id: automation.automation_instances.find_by(process_on: today + 1.day + 1.month).id,
                  due_date: (today + 1.day + 1.month).to_date.iso8601,
                  emoji: '🍆',
                  status: 'pending'
                },
                {
                  item_type: Automation.name,
                  id: automation.id,
                  due_date: (today + 1.day + 2.months).to_date.iso8601,
                  emoji: '🍆',
                  status: 'not_yet_created'
                }
              )
            end
          end

          context 'insufficient app version' do
            let(:app_version) { '4.3.1' }

            it 'does not include bills from before reserve window start (today)' do
              expect(result.schedule).to_not(
                include(
                  {
                    bill_id: monthly_bill.id,
                    item_type: 'Bill',
                    id: monthly_bill.id,
                    due_date: (today - 4.days).to_date.iso8601,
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
                 starts_on: today - 1.day,
                 day_one: (today + 1.day).mday,
                 emoji: '🍐'
        end

        let!(:weekly_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: today - 1.day,
                 day_one: (today + 1.day).wday,
                 emoji: '1️⃣'
        end

        let!(:second_smart_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: today - 1.day,
                 day_one: (today + 2.days).wday,
                 emoji: '2️⃣'
        end

        let!(:third_smart_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: today - 1.day,
                 day_one: (today + 3.days).wday,
                 emoji: '3️⃣'
        end

        let!(:fourth_smart_bill) do
          create :bill,
                 creator: user,
                 frequency: :weekly,
                 starts_on: today + 1.week,
                 day_one: (today + 1.week).wday,
                 emoji: '4️⃣'
        end

        it 'presents results for both', :aggregate_failures do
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

          it 'removes the bill from upcoming', :aggregate_failures do
            expect(result.flex_reserve.upcoming_bills).to be_empty
          end
        end

        context 'bill payments are paid' do
          before do
            monthly_bill.bill_payments.next_in_window.update(
              transaction_appeared_at: today
            )
          end

          it 'removes the bill from upcoming', :aggregate_failures do
            expect(result.flex_reserve.upcoming_bills).to be_empty
          end
        end
      end
    end
  end
end
