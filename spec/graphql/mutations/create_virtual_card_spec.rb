require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateVirtualCard do
  let!(:virtual_card_product) { create(:card_product, modality: 'virtual') }
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(account_id: account.id)).to eq OpenStruct.new(
             card: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the bank doesnt support virtual cards' do
        account.bank_features.find_by(name: :virtual_cards).disable!
        expect(subject.resolve(account_id: account.id)).to eq OpenStruct.new(
             card: nil,
             errors: [
               {
                 path: %w[attributes account],
                 message: 'Virtual cards are not allowed for this account.'
               }
             ]
           )
      end

      it 'returns an error if the user doesnt have access to the account ' do
        account2 = create(:account)
        expect(subject.resolve(account_id: account2.id)).to eq OpenStruct.new(
             card: nil,
             errors: [
               {
                 path: %w[attributes accountId],
                 message: 'That account could not be found'
               }
             ]
           )
      end

      it 'returns the expected response when the issuer can issue well' do
        card = build(:card, user: user, account: account)
        iss = Cards::VirtualIssuer.new(account: account, user: user)
        expect(iss).to receive(:card).at_least(1).times.and_return card
        expect(iss).to receive(:process).and_return true
        expect(Cards::VirtualIssuer).to receive(:new).with(
          account: account,
          user: user
        ).and_return iss
        r = subject.resolve(account_id: account.id)
        expect(r.errors).to eq []
        expect(r.card).to eq card
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createVirtualCard($input: CreateVirtualCardInput!) {
        createVirtualCard(input: $input) {
          card {
            id
            status
          }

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
            account_id: account.id
          }
        },
        context: ctx
      )
    end

    let(:card) { build(:card, id: 1234) }

    before do
      user.account_ownerships.first.update(tp_owner_id: 'abc123')
      allow_any_instance_of(Cards::VirtualIssuer).to receive(
        :card
      ).and_return card
      allow_any_instance_of(Cards::VirtualIssuer).to receive(
        :process
      ).and_return true
    end

    it 'should return the expected response' do
      c = response.data.dig('createVirtualCard', 'card')
      expect(c['id']).to eq '1234'
      expect(c['status']).to eq 'unactivated'
    end
  end
end
