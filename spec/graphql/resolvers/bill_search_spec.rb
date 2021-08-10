require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillSearch do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:bcp) do
    create(:bill_counterparty, name: 'Verizon', creator: user, account: account)
  end
  let!(:bill) do
    create(
      :bill,
      bill_counterparty: bcp,
      name: 'Verizon Wireless',
      creator: user,
      account: account,
      day_one: 1,
      frequency: 'monthly',
      starts_on: Date.current
    )
  end
  let(:bcp2) do
    create(
      :bill_counterparty,
      name: 'American Express',
      creator: user,
      account: account
    )
  end
  let!(:bill2) do
    create(
      :bill,
      bill_counterparty: bcp2,
      name: 'AMEX',
      creator: user,
      account: account,
      day_one: 1,
      frequency: 'monthly',
      starts_on: Date.current
    )
  end
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(search: 'verizon')
        ).to eq Bill.none
      end
    end

    context 'with an authenticated user' do
      it 'returns matching non-duplicated bills by name' do
        r = subject.resolve(search: 'verizon').to_a
        expect(r).to eq [bill]
      end

      it 'doesnt return non-matching bills' do
        expect(subject.resolve(search: 'vzw').to_a).to eq []
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query billSearch($search: String!) {
          billSearch(search: $search) {
            id
          }
        }
      GRAPHQL

    context 'bills type' do
      let(:response) do
        query(query_string, variables: { search: 'verizon' }, context: context)
      end

      it 'should return the expected response' do
        expect(response.data['billSearch'][0]['id']).to eq bill.id.to_s
      end
    end
  end
end
