require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Transfer do
  let(:admin) { create :admin }
  let(:ctx) { { current_admin: admin } }
  let(:account) { create :account }
  let(:xfer) { create :transfer, :wire, account: account }
  let(:counterparty) { xfer.to }
  before do
    allow_any_instance_of(Counterparty).to receive(
      :account_number
    ).and_return '123456789'
    allow_any_instance_of(Counterparty).to receive(
      :routing_number
    ).and_return '987654321'
  end

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(subject.resolve(id: xfer.id)).to eq xfer
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminTransfer($id: ID!) {
        adminTransfer(id: $id) {
          id
          to {
            ... on Counterparty {
              id
              accountNumber
              routingNumber
            }
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { id: xfer.id }, context: ctx)
    end

    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(response.data['adminTransfer']).to match(
        'id' => xfer.id.to_s,
        'to' => {
          'id' => counterparty.id.to_s,
          'accountNumber' => '123456789',
          'routingNumber' => '987654321'
        }
      )
    end
  end
end
