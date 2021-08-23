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
      it 'returns an error if the account is from miser' do
        account.update(bank_client: 'miser')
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

      context 'user does not have an owner id' do
        it 'returns an error' do
          expect(subject.resolve(account_id: account.id)).to eq OpenStruct.new(
               card: nil,
               errors: [
                 {
                   path: %w[attributes user],
                   message: 'Does not have a valid owner ID to issue a card to'
                 }
               ]
             )
        end
      end

      context 'user has a valid owner id' do
        before { user.account_ownerships.first.update(tp_owner_id: 'abc123') }

        it 'generates an issue record and attempts to issue it' do
          iss = Cards::Issuer.new(card_issue_record: CardIssueRecord.new)
          expect(iss).to receive(:issue)
          expect(Cards::Issuer).to receive(:new).and_return iss
          expect { subject.resolve(account_id: account.id) }.to change(
            CardIssueRecord,
            :count
          ).by(1)
        end

        it 'returns the expected response when the issuer can issue well' do
          card = build(:card, user: user, account: account)
          iss = Cards::Issuer.new(card_issue_record: CardIssueRecord.new)
          expect(iss).to receive(:issue)
          expect(iss).to receive(:card).at_least(1).times.and_return card
          expect(Cards::Issuer).to receive(:new).and_return iss
          r = subject.resolve(account_id: account.id)
          expect(r.errors).to eq []
          expect(r.card).to eq card
        end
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
      expect_any_instance_of(Cards::Issuer).to receive(:issue)
      expect_any_instance_of(Cards::Issuer).to receive(:card)
        .at_least(1)
        .times.and_return card
    end

    it 'should return the expected response' do
      c = response.data.dig('createVirtualCard', 'card')
      expect(c['id']).to eq '1234'
      expect(c['status']).to eq 'unactivated'
    end
  end
end
