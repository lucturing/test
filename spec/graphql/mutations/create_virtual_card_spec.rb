require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateVirtualCard, :include_vault_client do
  let!(:virtual_card_product) { create(:card_product, modality: 'virtual') }
  let(:account) { create(:account, include_tp_owner_ids: true) }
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

      it 'returns an error if the user doesnt have access to the account' do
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

      context 'when the user is not a zeta+ subscriber and has already met the total limit' do
        let!(:existing_card) do
          create(
            :card,
            :virtual,
            status: :active,
            user: user,
            account: account,
            created_at: 1.month.ago
          )
        end

        it 'returns an error' do
          expect(subject.resolve(account_id: account.id)).to eq OpenStruct.new(
               card: nil,
               errors: [
                 {
                   path: %w[attributes user],
                   message:
                     'You have exceeded the card creation limit for this account.'
                 }
               ]
             )
        end
      end

      context 'when the user is not a zeta+ subscriber and has already met the issuance limit' do
        let!(:existing_card) do
          create(
            :card,
            :virtual,
            status: :terminated,
            user: user,
            account: account,
            created_at: 1.day.ago
          )
        end

        it 'returns an error' do
          expect(subject.resolve(account_id: account.id)).to eq OpenStruct.new(
               card: nil,
               errors: [
                 {
                   path: %w[attributes user],
                   message:
                     'You have exceeded your weekly card creation limit across all your accounts.'
                 }
               ]
             )
        end
      end

      context 'when the user is a paying zeta+ subscriber and has not already met the issuance limit' do
        let!(:existing_card) do
          create(
            :card,
            :virtual,
            user: user,
            account: account,
            created_at: 1.day.ago
          )
        end

        let!(:subscription) do
          create(
            :subscription,
            :paid,
            :active,
            subscriber: create(:household, teams: [account.team])
          )
        end

        it 'returns the expected response' do
          expect do
            expect(subject.resolve(account_id: account.id)).to eq OpenStruct
                 .new(card: user.reload.cards.virtual.last, errors: [])
          end.to change { user.cards.virtual.count }.by(1)
        end
      end

      it 'returns the expected response when the issuer can issue well' do
        card = build(:card, user: user, account: account)
        iss = Cards::VirtualIssuer.new(account: account, user: user)
        expect(iss).to receive(:card).at_least(1).times.and_return card
        expect(iss).to receive(:process).and_return true
        expect(Cards::VirtualIssuer).to receive(:new).with(
          account: account,
          user: user,
          template: 'standard'
        ).and_return iss
        r = subject.resolve(account_id: account.id)
        expect(r.errors).to eq []
        expect(r.card).to eq card
      end

      context 'if an unsubscribed user tries to issue a single-use card' do
        # TODO: This will fail until fixed in a separate PR (#1227; https://github.com/AskZeta/wasabi-platform/pull/1227/files#diff-cc88adea946e29a94623db5f7aadfe3f0a3a79704671c92cca53931bae45d744R94)
        it 'returns an error' do
          r = subject.resolve(account_id: account.id, template: 'single_use')

          expect(r.errors).to eq [
               {
                 path: %w[attributes account],
                 message:
                   'You must be a Zeta Plus subscriber to issue a non-standard card.'
               }
             ]
          expect(r.card).to eq nil
        end
      end

      context 'if a subscribed user tries to issue a custom card' do
        let!(:subscription) do
          create(
            :subscription,
            :active,
            subscriber: create(:household, teams: [account.team])
          )
        end

        it 'issues the card' do
          r = subject.resolve(account_id: account.id, template: 'single_use')

          expect(r.errors).to eq []
          expect(r.card).to have_attributes(
            template: 'single_use',
            terminate_after_first_use: true
          )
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
            template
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
      expect(c['template']).to eq 'standard'
    end
  end
end
