require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::CatchUpBillPayments, :include_vault_client do
  let(:account) { create(:account, last_available_balance: 1_000_00) }
  let!(:user) { account.users.first }
  let(:params) { { account_id: account.id } }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:today) { DateTime.parse('26/2/2025') }
  let!(:automation) do
    Timecop.freeze(today) do
      create(:automation, :with_rules, account:)
    end
  end
  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(**params).bill_payments).to eq BillPayment.none
    end
  end

  context 'user is signed in' do
    context 'user has no bills that are underfunded' do
      it 'returns nothing' do
        expect(subject.resolve(**params).bill_payments).to eq BillPayment.none
      end
    end

    context 'user has partially funded bill' do
      Timecop.freeze(DateTime.parse('26/2/2025')) do
        let!(:bill) do
          create(
            :bill,
            account:,
            amount_in_cents: 10_00,
            frequency: 'weekly',
            day_one: today.wday + 1,
            reserve_mode: 'manual',
            creator: user
          ).tap do |b|
            b.bill_reserve.update(balance_in_cents: 9_00)
          end
        end

        it 'returns expected results' do
          expect(subject.resolve(**params).bill_payments
          .map(&:catch_up_amount_in_cents)).to eq(
            [
              1_00,
              10_00,
              10_00,
              10_00
            ]
          )
        end
      end
    end
  end

  describe 'integration' do
    let!(:bill) do
      create(
        :bill,
        account:,
        amount_in_cents: 10_00,
        frequency: 'weekly',
        day_one: today.wday + 1,
        reserve_mode: 'manual',
        creator: user
      ).tap do |b|
        b.bill_reserve.update(balance_in_cents: 9_00)
      end
    end
    let(:query_string) { <<-GRAPHQL }
        query catchUpBillPayments($accountId: ID!) {
          catchUpBillPayments(accountId: $accountId) {
            achCompletionDate
            billPayments {
              id
              catchUpAmountInCents
            }
          }
        }
    GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: { account_id: account.id },
        context: {
          current_user: user
        }
      )
    end

    it 'should return the expected response' do
      puts response.inspect if response.errors.present?
      expect(response.data).to eq(
        'catchUpBillPayments' => {
          'achCompletionDate' => ::Transfers::Estimators::IncomingAch.new(
            process_on: Date.current,
            service: ::Transfer::DEFAULT_SERVICE
          ).completion_date.iso8601,
          'billPayments' =>
          bill.bill_payments_for_reserve_list.map do |pmt|
            {
              'id' => pmt.id.to_s,
              'catchUpAmountInCents' => pmt.catch_up_amount_in_cents
            }
          end
        }
      )
    end
  end
end
