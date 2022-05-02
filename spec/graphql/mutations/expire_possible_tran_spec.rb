require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::ExpirePossibleTran do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator: account.users.first) }
  let(:xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      amount_in_cents: 100,
      creator: account.users.first
    )
  end
  let(:possible_tran) { xfer.prediction_items.first.possible_trans.first }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let(:resolve) { subject.resolve(id: possible_tran.id) }

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { resolve }.to_not raise_error
    end

    context 'without a logged in user' do
      let(:context) { { current_user: nil } }

      it 'returns an error' do
        expect(resolve).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns an error if the PT cant be found' do
        expect(subject.resolve(id: 1234)).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'expires the PT if valid' do
        expect(possible_tran.expired_at).to eq nil
        result = resolve
        expect(result.ok).to eq true
        expect(result.errors).to eq []
        expect(possible_tran.reload.expired_at).to_not eq nil
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation expirePossibleTran($input: ExpirePossibleTranInput!) {
        expirePossibleTran(input: $input) {
          ok

          errors {
            path
            message
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: possible_tran.id
          }
        },
        context: context
      )
    end

    it 'should return the expected response' do
      result = response.data.dig('expirePossibleTran')
      expect(result['ok']).to eq true
    end
  end
end
