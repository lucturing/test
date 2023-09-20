require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditCardPositions do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:card_1) do
    create(:card, :physical, account: account, user: user, position: 3)
  end

  let(:card_2) do
    create(:card, :virtual, account: account, user: user, position: 1)
  end

  let(:card_3) do
    create(:card, :virtual, account: account, user: user, position: 2)
  end

  let(:other_card) do
    create(
      :card,
      :virtual,
      account: create(:account, owners: [user]),
      user: user
    )
  end

  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  context 'without an authenticated user' do
    let(:ctx) { {} }

    it 'returns an error response' do
      expect(
        subject.resolve(
          account_id: account.id,
          card_positions: [
            { id: card_1.id, position: 1 },
            { id: card_2.id, position: 2 },
            { id: card_3.id, position: 3 }
          ]
        )
      ).to eq OpenStruct.new(
           cards: nil,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with an authenticated user' do
    it 'updates the card positions', :aggregate_failures do
      expect do
        resp =
          subject.resolve(
            account_id: account.id,
            card_positions: [
              { id: card_1.id, position: 1 },
              { id: card_2.id, position: 2 },
              { id: card_3.id, position: 3 }
            ]
          )
        expect(resp.errors).to eq []
      end.to(
        change { card_1.reload.position }
          .to(1)
          .and(
            change { card_2.reload.position }
              .to(2)
              .and(change { card_3.reload.position }.to(3))
          )
      )
    end

    context 'when the card does not belong to the account' do
      it 'returns an error response' do
        expect(
          subject.resolve(
            account_id: account.id,
            card_positions: [
              { id: card_1.id, position: 1 },
              { id: card_2.id, position: 2 },
              { id: other_card.id, position: 3 }
            ]
          )
        ).to eq OpenStruct.new(
             cards: nil,
             errors: [
               {
                 path: %w[attributes id],
                 message:
                   'All cards must belong to the current user and account.'
               }
             ]
           )
      end

      it 'does not update any card positions' do
        expect do
          subject.resolve(
            account_id: account.id,
            card_positions: [
              { id: card_1.id, position: 1 },
              { id: card_2.id, position: 2 },
              { id: other_card.id, position: 3 }
            ]
          )
        end.not_to(
          change do
            [
              card_1.reload.position,
              card_2.reload.position,
              other_card.reload.position
            ]
          end
        )
      end
    end

    context 'when duplicate positions are provided' do
      it 'returns an error response' do
        expect(
          subject.resolve(
            account_id: account.id,
            card_positions: [
              { id: card_1.id, position: 1 },
              { id: card_2.id, position: 1 },
              { id: card_3.id, position: 3 }
            ]
          )
        ).to eq OpenStruct.new(
             cards: nil,
             errors: [
               {
                 path: %w[attributes position],
                 message: 'All positions must be unique.'
               }
             ]
           )
      end

      it 'does not update any card positions' do
        expect do
          subject.resolve(
            account_id: account.id,
            card_positions: [
              { id: card_1.id, position: 1 },
              { id: card_2.id, position: 1 },
              { id: card_3.id, position: 3 }
            ]
          )
        end.not_to(
          change do
            [
              card_1.reload.position,
              card_2.reload.position,
              card_3.reload.position
            ]
          end
        )
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation editCardPositions($input: EditCardPositionsInput!) {
        editCardPositions(input: $input) {
          cards {
            id
            position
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
            account_id: account.id,
            card_positions: [
              { id: card_1.id, position: 1 },
              { id: card_2.id, position: 2 },
              { id: card_3.id, position: 3 }
            ]
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      puts response.inspect if response.errors.present?

      c = response.data['editCardPositions']

      expect(c['errors']).to be_blank
      expect(c['cards']).to match_array(
        [
          { 'id' => card_1.id.to_s, 'position' => 1 },
          { 'id' => card_2.id.to_s, 'position' => 2 },
          { 'id' => card_3.id.to_s, 'position' => 3 }
        ]
      )
    end
  end
end
