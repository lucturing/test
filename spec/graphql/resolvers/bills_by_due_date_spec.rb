require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillsByDueDate, :include_vault_client do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:yesterday) { today - 1.day }
  let(:today) { Date.current }

  let!(:bill) do
    Timecop.freeze(yesterday) do
      create(
        :bill,
        creator: user,
        account:,
        day_one: today.day,
        frequency: 'monthly',
        starts_on: yesterday
      )
    end
  end

  let(:bp) { bill.bill_payments.find_by(due_date: today) }

  let!(:flex_bill) do
    Timecop.freeze(yesterday) do
      create(
        :bill,
        :autopay,
        reserve_mode: 'manual',
        creator: user,
        account:,
        day_one: today.day,
        frequency: 'monthly',
        starts_on: yesterday
      )
    end
  end
  let(:flex_bp) { flex_bill.bill_payments.find_by(due_date: today) }

  let(:ctx) { { current_user: user } }
  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without a signed-in user' do
      let(:ctx) { {} }

      it 'returns nothing' do
        expect(
          subject.resolve(account_id: account.id, due_date: today)
        ).to be nil
      end
    end

    context 'user signed in' do
      it 'returns bills due on this date' do
        expect(
          subject.resolve(account_id: account.id, due_date: today)
        ).to contain_exactly(
          an_object_having_attributes(bill:, bill_payment: bp),
          an_object_having_attributes(bill: flex_bill, bill_payment: flex_bp)
        )
      end

      it 'returns bills due on a future date' do
        result = subject.resolve(
          account_id: account.id,
          due_date: today + 1.month
        )
        expect(result[1].item).to have_attributes(
          bill:,
          bill_payment:
            OpenStruct.new(
              id: nil,
              due_date: today + 1.month,
              amount_in_cents: bill.amount_in_cents,
              reserved_in_cents: 0,
              underfunded?: false,
              status: 'not_yet_created'
            ),
          item: an_object_having_attributes(
            amount_in_cents: bill.amount_in_cents,
            autopay: false,
            category: bill.category,
            due_date: today + 1.month,
            emoji: bill.emoji,
            id: bill.id,
            item_type: 'Bill',
            name: bill.name,
            reserved_in_cents: 0,
            reserve_mode: 'smart',
            status: 'not_yet_created',
            underfunded: false
          )
        )

        #   expect(
        #     result
        # ).to(
        #     match(
        #       [
        #         an_object_having_attributes

        #         ,
        #         an_object_having_attributes(
        #           bill: flex_bill,
        #           bill_payment:
        #             OpenStruct.new(
        #               id: nil,
        #               due_date: today + 1.month,
        #               amount_in_cents: flex_bill.amount_in_cents,
        #               reserved_in_cents: 0,
        #               underfunded?: false,
        #               status: 'not_yet_created'
        #             ),
        #           item: an_object_having_attributes(
        #             amount_in_cents: flex_bill.amount_in_cents,
        #             autopay: true,
        #             category: flex_bill.category,
        #             due_date: today + 1.month,
        #             emoji: flex_bill.emoji,
        #             id: flex_bill.id,
        #             item_type: 'BillPayment',
        #             name: flex_bill.name,
        #             reserved_in_cents: 0,
        #             reserve_mode: 'manual',
        #             status: 'not_yet_created',
        #             underfunded: false
        #           )
        #         )
        #       ]
        # )
        # )
      end

      context 'no bills due on this date' do
        it 'returns an empty collection' do
          expect(
            subject.resolve(account_id: account.id, due_date: today + 1.day)
          ).to eq([])
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query billsByDueDate($accountId: ID!, $dueDate: ISO8601Date!) {
        billsByDueDate(accountId: $accountId, dueDate: $dueDate) {
          bill {
            id
            emoji
            name
            autopay
            reserveMode
          }
          billPayment {
            id
            dueDate
            amountInCents
            reservedInCents
            underfunded
            status
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          page: 2,
          per_page: 2,
          account_id: account.id,
          due_date: today.iso8601
        },
        context: ctx
      )
    end

    # Delete one BP so we can test serialization of scheduled-only
    before { bp.destroy! }
    it 'returns expected data in the right format' do
      items = response.data['billsByDueDate']
      expected = [
        {
          'bill' => {
            'autopay' => false,
            'emoji' => bill.emoji,
            'id' => bill.id.to_s,
            'name' => bill.name,
            'reserveMode' => 'smart'
          },
          'billPayment' => {
            'amountInCents' => bill.amount_in_cents,
            'dueDate' => today.iso8601,
            'id' => nil,
            'reservedInCents' => 0,
            'status' => 'not_yet_created',
            'underfunded' => false
          }
        },
        {
          'bill' => {
            'autopay' => true,
            'emoji' => flex_bill.emoji,
            'id' => flex_bill.id.to_s,
            'name' => flex_bill.name,
            'reserveMode' => 'manual'
          },
          'billPayment' => {
            'amountInCents' => flex_bp.amount_in_cents,
            'dueDate' => today.iso8601,
            'id' => flex_bp.id.to_s,
            'reservedInCents' => 0,
            'status' => flex_bp.status,
            'underfunded' => true
          }
        }
      ]
      expect(items).to contain_exactly(*expected)
    end
  end
end
