require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillCounterparties do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }

  let!(:bcp) { create(:bill_counterparty, creator: user, account: account) }
  let!(:partner_bcp) do
    create(
      :bill_counterparty,
      creator: user.onboarding_partner,
      account: account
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
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns bill counterparties for the user and partner' do
        expect(subject.resolve.to_a).to match_array([bcp, partner_bcp])
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query billCounterparties {
          billCounterparties {
            id
            name
            streetAddress1
            streetAddress2
            city
            state
            zipcode
            account {
              id
            }
          }
        }
      GRAPHQL

    context 'billCounterparty type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        first = response.data['billCounterparties'][0]
        expect(first['id']).to eq bcp.id.to_s
        expect(first['name']).to eq bcp.name
        expect(first['streetAddress1']).to eq bcp.street_address_1
        expect(first['streetAddress2']).to eq bcp.street_address_2
        expect(first['city']).to eq bcp.city
        expect(first['state']).to eq bcp.state
        expect(first['zipcode']).to eq bcp.zipcode
        expect(first['account']['id']).to eq account.id.to_s
      end
    end
  end
end
