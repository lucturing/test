require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateVirtualCard do
  let!(:virtual_card_product) { create(:card_product, modality: 'virtual') }
  let(:account) { create(:account, bank_client: Vault::Client::TP_FBO_KEY) }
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
        account.bank.update(virtual_cards: false)
        expect(subject.resolve(account_id: account.id)).to eq OpenStruct.new(
             card: nil,
             errors: [
               {
                 path: %w[attributes accountId],
                 message: 'This account is not eligible for virtual cards'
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
        iss = Cards::InstantIssueVirtual.new(account: account, user: user)
        expect(iss).to receive(:process).and_return card
        expect(Cards::InstantIssueVirtual).to receive(:new).with(
          account: account,
          user: user,
          auto_activate: true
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
      expect_any_instance_of(Cards::InstantIssueVirtual).to receive(
        :process
      ).and_return card
    end

    it 'should return the expected response' do
      c = response.data.dig('createVirtualCard', 'card')
      expect(c['id']).to eq '1234'
      expect(c['status']).to eq 'unactivated'
    end
  end
end
