require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillReserveIndex, :include_vault_client do
  let(:account) { create(:account, :with_limits, bill_reserve_window_days: 30) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }

  let(:bill) do
    ->(**kwargs) do
      create(
        :bill,
        creator: user,
        account: account,
        starts_on: Date.yesterday,
        **kwargs
      )
    end
  end
  let(:schedule_status_for) do
    ->(bill, date) do
      bill.bill_payments.find_by(due_date: date)&.status || 'not_yet_created'
    end
  end
  let(:context) { { current_user: user, current_app_version: '4.3.2' } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(account_id: account.id)
        ).to be nil
      end
    end

    context 'with an authenticated user' do
      it 'returns expected response' do
        expect(subject.resolve(account_id: account.id).to_h).to eq(
          {
            flex_reserve: {
              reserve_balance_in_cents: 0,
              reserve_target_in_cents: 0,
              upcoming_bills: []
            },
            schedule: [],
            smart_reserve: {
              reserve_balance_in_cents: 0,
              reserve_target_in_cents: 0,
              upcoming_bills: []
            },
            total_reserve_balance_in_cents: 0,
            total_reserve_target_in_cents: 0
          }
        )
      end

      describe 'timezone awareness' do
        let(:account_get_response) do
          Vault::Responses::TreasuryPrime.new(
            OpenStruct.new(
              {
                status: 200,
                body: { available_balance: 200, current_balance: 200 }.to_json
              }
            )
          )
        end
        let!(:bp_today) do
          create :bill_payment,
                 due_date: Date.parse('2022-08-01'),
                 account: account,
                 bill:
                   create(
                     :bill,
                     :skip_payment_creation,
                     name: 'Todays Problem',
                     day_one: 1,
                     starts_on: Date.yesterday,
                     creator: user,
                     account: account
                   )
        end

        let!(:bp_tomorrow) do
          create :bill_payment,
                 due_date: Date.parse('2022-08-02'),
                 account: account,
                 bill:
                   create(
                     :bill,
                     :skip_payment_creation,
                     name: 'Tomorrows Problem',
                     starts_on: Date.yesterday,
                     day_one: 2,
                     creator: user,
                     account: account
                   )
        end

        context 'user is in EST and its past midnight UTC' do
          let(:now_utc) { Time.parse('2022-08-02 00:05:00 -0000') }
          before do
            user.update!(timezone: 'America/New_York')
            account.update!(bill_reserve_window_days: 1)
            Timecop.freeze(now_utc)
          end
          after { Timecop.return }

          it 'returns only todays bills' do
            resp = subject.resolve(account_id: account.id)
            expect(resp[:smart_reserve][:upcoming_bills]).to contain_exactly(
              bp_today.bill
            )
          end

          it 'returns the correct target & reserve amounts' do
            resp = subject.resolve(account_id: account.id)
            expect(resp[:total_reserve_target_in_cents]).to eq bp_today
                 .amount_in_cents
            expect(resp[:total_reserve_balance_in_cents]).to eq bp_today
                 .amount_in_cents
          end
        end

        context 'user is in EST and its past midnight EST' do
          let(:now_utc) { Time.parse('2022-08-02 05:05:00 -0000') }

          before do
            user.update!(timezone: 'America/New_York')
            account.update!(bill_reserve_window_days: 1)
            Timecop.freeze(now_utc)
          end
          after { Timecop.return }

          it 'returns yesterday and todays bills' do
            resp = subject.resolve(account_id: account.id)
            expect(resp[:smart_reserve][:upcoming_bills].map(&:name)).to eq(
              [bp_today.bill, bp_tomorrow.bill].map(&:name)
            )
          end

          it 'returns the correct target & reserve amounts' do
            resp = subject.resolve(account_id: account.id)
            expect(resp[:total_reserve_target_in_cents]).to eq(
              bp_today.amount_in_cents + bp_tomorrow.amount_in_cents
            )
            expect(resp[:total_reserve_balance_in_cents]).to eq(
              bp_today.amount_in_cents + bp_tomorrow.amount_in_cents
            )
          end
        end
      end

      context 'with bills and balance' do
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

        let!(:weekly_bill) do
          bill[
            reserve_mode: 'manual',
            frequency: 'weekly',
            day_one: 1.day.from_now.wday,
            emoji: '1️⃣'
          ]
        end

        let!(:monthly_bill) do
          bill[
            reserve_mode: 'smart',
            frequency: 'monthly',
            day_one: 1.day.from_now.mday,
            emoji: '2️⃣'
          ]
        end

        let!(:other_monthly_bill) do
          bill[
            reserve_mode: 'smart',
            frequency: 'monthly',
            day_one: 2.days.from_now.mday,
            emoji: '3️⃣'
          ]
        end

        let!(:other_weekly_bill) do
          bill[
            reserve_mode: 'smart',
            frequency: 'weekly',
            day_one: 1.week.from_now.wday,
            emoji: '4️⃣'
          ]
        end

        let!(:another_weekly_bill) do
          bill[
            reserve_mode: 'smart',
            frequency: 'weekly',
            day_one: 2.weeks.from_now.wday,
            emoji: '5️⃣'
          ]
        end

        it 'returns expected response', :aggregate_errors do
          resp = subject.resolve(account_id: account.id)

          expect(resp[:smart_reserve]).to include(
            reserve_balance_in_cents: 600,
            reserve_target_in_cents: 600,
            upcoming_bills:
              a_collection_containing_exactly(
                monthly_bill,
                other_monthly_bill,
                other_weekly_bill,
                another_weekly_bill
              )
          )
          expect(resp[:flex_reserve]).to eq(
            reserve_balance_in_cents: 400,
            reserve_target_in_cents: 1400,
            upcoming_bills: [weekly_bill]
          )
          expected_sched =
            [
              weekly_bill,
              monthly_bill,
              other_monthly_bill,
              other_weekly_bill,
              another_weekly_bill
            ].flat_map do |bill|
              bill
                .reload
                .schedule
                .map do |d|
                  {
                    bill_id: bill.id,
                    due_date: d,
                    emoji: bill.emoji,
                    status: schedule_status_for[bill, d]
                  }
                end
            end.sort_by { |s| s[:due_date] }
          expect(resp[:schedule]).to match_array(expected_sched)
          expect(resp[:total_reserve_balance_in_cents]).to eq 1000
          expect(resp[:total_reserve_target_in_cents]).to eq 2000
        end
      end
    end
  end

  describe 'integration' do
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

    let!(:weekly_bill) do
      bill[
        reserve_mode: 'manual',
        frequency: 'weekly',
        day_one: 1.day.from_now.wday
      ]
    end

    let!(:monthly_bill) do
      bill[
        reserve_mode: 'smart',
        frequency: 'monthly',
        day_one: 1.day.from_now.mday
      ]
    end

    let(:query_string) { <<-GRAPHQL }
        query billReserveIndex($accountId: ID!) {
          billReserveIndex(accountId: $accountId) {
            totalReserveBalanceInCents
            totalReserveTargetInCents
            schedule {
              dueDate
              emoji
              billId
              status
            }
            smartReserve {
              reserveBalanceInCents
              reserveTargetInCents
              upcomingBills {
                id
                nextBillPayment {
                  dueDate
                  reservedInCents
                }
              }
            }
            flexReserve {
              reserveBalanceInCents
              reserveTargetInCents
              upcomingBills {
                id
                nextBillPayment {
                  dueDate
                  reservedInCents
                }
              }
            }
          }
        }
      GRAPHQL

    context 'bills type' do
      let(:response) do
        query(
          query_string,
          variables: {
            account_id: account.id
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['billReserveIndex']).to include(
          {
            'flexReserve' => {
              'reserveBalanceInCents' => 400,
              'reserveTargetInCents' => 1400,
              'upcomingBills' => [
                {
                  'id' => weekly_bill.id.to_s,
                  'nextBillPayment' => {
                    'dueDate' =>
                      weekly_bill.bill_payments.next_in_window.due_date.to_s,
                    'reservedInCents' =>
                      weekly_bill.bill_payments.next_in_window.reserved_in_cents
                  }
                }
              ]
            },
            'schedule' =>
              a_collection_containing_exactly(
                *[
                  *weekly_bill.schedule.map do |d|
                    {
                      'billId' => weekly_bill.id.to_s,
                      'dueDate' => d,
                      'emoji' => weekly_bill.emoji,
                      'status' => schedule_status_for[weekly_bill, d]
                    }
                  end,
                  *monthly_bill.schedule.map do |d|
                    {
                      'billId' => monthly_bill.id.to_s,
                      'dueDate' => d,
                      'emoji' => monthly_bill.emoji,
                      'status' => schedule_status_for[monthly_bill, d]
                    }
                  end
                ].sort_by { |s| s['dueDate'] }
              ),
            'smartReserve' => {
              'reserveBalanceInCents' => 600,
              'reserveTargetInCents' => 600,
              'upcomingBills' => [
                {
                  'id' => monthly_bill.id.to_s,
                  'nextBillPayment' => {
                    'dueDate' =>
                      monthly_bill.bill_payments.next_in_window.due_date.to_s,
                    'reservedInCents' =>
                      monthly_bill.bill_payments.next_in_window
                        .reserved_in_cents
                  }
                }
              ]
            },
            'totalReserveBalanceInCents' => 1000,
            'totalReserveTargetInCents' => 2000
          }
        )
      end
    end
  end
end
