require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::IssueCard, :include_vault_client do
  let(:user) { account.users.first }
  let(:account) do
    create(:account, include_tp_owner_ids: true, account_type: 'individual')
  end
  let(:ctx) { { current_user: user } }
  let(:params) { { account_id: account.id } }
  let!(:card_product) { create :card_product }

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          card: nil,
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'creates a new card record' do
        expect { subject.resolve(**params) }.to(
          change { user.cards.count }.by(1)
        )
      end

      it 'returns the expected response if successful' do
        expect(subject.resolve(**params)).to have_attributes(
          card: user.cards.where(account: account).last,
          errors: []
        )
      end

      context 'user already has a card on this account' do
        let!(:existing_card) do
          create(
            :card,
            account: account,
            user: user,
            card_product: card_product,
            modality: 'physical'
          )
        end

        it 'does not issue a new card to them' do
          expect(user.cards.where(account: account).count).to eq(1)
          expect(subject.resolve(**params.merge)).to have_attributes(
            card: existing_card,
            errors: []
          )
          expect(user.cards.where(account: account).count).to eq(1)
        end

        context 'account has has the cards_issued_at timestamp set' do
          before { account.update(cards_issued_at: Time.current) }

          it 'does not issue a card to them and returns an error' do
            expect(subject.resolve(**params)).to have_attributes(
              card: nil,
              errors: [
                {
                  message: 'This account has already issued cards.',
                  path: %w[attributes accountId]
                }
              ]
            )
          end

          context 'skip issuable check is true' do
            let(:params) do
              { account_id: account.id, skip_issuable_check: true }
            end

            it 'does not issue a new card to them' do
              expect(user.cards.where(account: account).count).to eq(1)
              expect(subject.resolve(**params.merge)).to have_attributes(
                card: user.cards.where(account: account).last,
                errors: []
              )
              expect(user.cards.where(account: account).count).to eq(1)
            end
          end
        end
      end
      context 'no users on the account are eligible for a free physical card' do
        let!(:cards) do
          account.users.each do |user|
            create(
              :card,
              :physical,
              status: 'terminated',
              account: account,
              user: user,
              card_product: card_product
            )
          end
        end

        it 'does not issue a new card and returns an error' do
          expect(subject.resolve(**params)).to have_attributes(
            card: nil,
            errors: [
              {
                message:
                  'Could not issue a card at this time. Please contact your Concierge for assistance.',
                path: %w[attributes accountId]
              }
            ]
          )
        end
      end

      context 'user does not own this account' do
        let(:params) { { account_id: create(:account).id } }

        it 'does not issue a card to them' do
          expect(subject.resolve(**params)).to have_attributes(
            card: nil,
            errors: [
              {
                message:
                  'Could not issue a card at this time. Please contact your Concierge for assistance.',
                path: %w[attributes accountId]
              }
            ]
          )
        end
      end

      context 'card issuance fails' do
        let(:card_create_response) do
          Vault::Responses::Generic.new(
            OpenStruct.new(status: 500, body: {}.to_json)
          )
        end

        it 'respond with an error' do
          expect(subject.resolve(**params)).to have_attributes(
            card: nil,
            errors: [
              {
                message:
                  'Card could not be issued at this time. Please contact your Zeta Concierge for assistance.',
                path: %w[attributes accountId]
              }
            ]
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation issueCard($input: IssueCardInput!) {
        issueCard(input: $input) {
          card { id }
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(gql_string, variables: { input: params }, context: ctx)
    end

    it 'should return the expected response' do
      expect(response.data['issueCard']).to match(
        'card' => {
          'id' => user.cards.last.id.to_s
        },
        'errors' => []
      )
    end
  end
end
