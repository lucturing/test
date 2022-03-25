require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::CheckDeposit do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let!(:check_deposit) do
    create(
      :check_deposit,
      to: account,
      creator: user,
      amount_in_cents: 1234,
      memo: 'hi',
      submitted_at: Time.now.utc,
      account: account
    )
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        r =
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(id: check_deposit.id)
        expect(r).to eq nil
      end
    end

    context 'with an authenticated admin' do
      it 'returns the check deposits for the user' do
        r = subject.resolve(id: check_deposit.id)
        expect(r).to eq check_deposit
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminCheckDeposit($id: ID!) {
          adminCheckDeposit(id: $id) {
            id
            amountInCents
            memo
          }
        }
      GRAPHQL

    context 'check deposits type' do
      let(:response) do
        query(
          query_string,
          variables: {
            id: check_deposit.id
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminCheckDeposit']['id']).to eq check_deposit.id
             .to_s
      end
    end
  end
end
