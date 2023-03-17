require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillPayments, :include_vault_client do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:bcp) { create :bill_counterparty, creator: user, account: account }

  let(:bill) do
    create(
      :bill,
      counterparty: create(:counterparty),
      account: account,
      creator: user,
      starts_on: Date.current,
      amount_in_cents: 10_000,
      frequency: 'monthly'
    )
  end
  let!(:pmt) do
    bill
      .bill_payments
      .first
      .tap { |p| p.update(deprecated_bill_counterparty_id: bcp.id) }
  end
  let!(:transfer) do
    create :transfer, :ach_credit, creator: user, from: account, source: pmt
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve).to eq BillPayment.none
    end
  end

  context 'user is signed in' do
    context 'associatable context' do
      it 'returns bill payments available for association' do
        expect(subject.resolve(context: 'associatable').to_a).to eq [pmt]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query billPayments($context: String, $limit: Int) {
          billPayments(context: $context, limit: $limit) {
            id
            amountInCents
            reservedInCents
            originalDueDate
            editable
            payable
            taggable
            transfer {
              id
              status
            }
            billCounterparty {
              id
            }
            bill {
              notes
              splitData {
                userId
                percentage
              }
            }
            sourceSynced
          }
        }
      GRAPHQL

    context 'bill payment type' do
      let(:response) do
        query(
          query_string,
          variables: {
            context: 'associatable'
          },
          context: {
            current_user: user
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data).to eq(
          'billPayments' => [
            {
              'id' => pmt.id.to_s,
              'amountInCents' => pmt.amount_in_cents,
              'originalDueDate' => pmt.original_due_date.to_date.iso8601,
              'reservedInCents' => 0, # no account balance so no reserve for you
              'sourceSynced' => false,
              'editable' => true,
              'payable' => false,
              'taggable' => true,
              'billCounterparty' => {
                'id' => bcp.id.to_s
              },
              'bill' => {
                'notes' => nil,
                'splitData' => []
              },
              'transfer' => {
                'id' => transfer.id.to_s,
                'status' => 'hold'
              }
            }
          ]
        )
      end
    end
  end
end
