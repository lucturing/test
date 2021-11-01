require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Bill do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let!(:bcp) do
    create(:bill_counterparty, creator: user, account: account, tp_id: nil)
  end
  let!(:bill) do
    create(
      :bill,
      bill_counterparty: bcp,
      day_one: 4,
      name: 'peanut butter',
      amount_in_cents: 100,
      frequency: 'monthly',
      account: account,
      creator: user,
      starts_on: Date.current
    )
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  let(:args) { { id: bill.id } }

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        context.update(current_admin: nil)
        expect(subject.resolve(args)).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'expects arguments' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect { subject.resolve(args) }.to_not raise_error
      end

      it 'returns bills an account has' do
        expect(subject.resolve(args)).to eq bill
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
          query adminBill($id: ID!) {
            adminBill(id: $id) {
              id
              amountInCents
              frequency
              dayOne
              name
            }
          }
          GRAPHQL

    context 'bill type' do
      let(:response) do
        query(query_string, variables: { id: bill.id }, context: context)
      end

      it 'should return the expected response' do
        expect(response.data['adminBill']).to eq(
          {
            'id' => bill.id.to_s,
            'amountInCents' => bill.amount_in_cents,
            'dayOne' => bill.day_one,
            'frequency' => bill.frequency,
            'name' => bill.name
          }
        )
      end
    end
  end
end
