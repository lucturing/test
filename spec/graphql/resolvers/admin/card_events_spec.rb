require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::CardEvents do
  let!(:account) { create(:account) }
  let(:admin) { create(:admin) }
  let(:context) { { current_admin: admin } }

  let!(:card) { create(:card, account:) }
  let!(:card_event) do
    create(
      :card_event,
      :auth_request,
      card:,
      currency: 'USD',
      merchant: create(:merchant)
    )
  end
  let(:args) { { card_id: card.id } }

  let(:subject) do
    described_class.new(object: nil, context:, field: nil)
  end

  let(:resolve) { subject.resolve(**args) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty collection' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(card_id: card.id)
        ).to eq OpenStruct.new(card_events: CardEvent.none, page_count: 0)
      end
    end

    context 'with an authenticated admin' do
      it 'returns the card events that belong to that card' do
        expect(subject.resolve(**args.merge(page: 1))).to have_attributes(
          card_events: [card_event],
          page_count: 1
        )
      end
    end

    it 'defaults to the first page if no arg is given' do
      expect(resolve).to have_attributes(
        card_events: [card_event],
        page_count: 1
      )
    end

    it 'handles a user_id argument' do
      expect(subject.resolve(user_id: card.user.id)).to have_attributes(
        card_events: [card_event],
        page_count: 1
      )
    end

    it 'returns an empty collect if the card being queried doesnt exist' do
      expect(subject.resolve(card_id: 1337)).to eq OpenStruct.new(
        card_events: CardEvent.none,
        page_count: 0
      )
    end

    it 'creates an admin log' do
      expect { resolve }.to change(AdminLog, :count).by(1)
    end
  end

  describe '#integration' do
    let(:query_type) { 'currentAdmin' }
    let(:query_string) { <<-GRAPHQL }
        query adminCardEvents($cardId: ID!, $page: Int) {
          adminCardEvents(cardId: $cardId, page: $page) {
            id
            pageCount
            cardEvents {
              id
              amountInCents
              currency
              merchantId
            }
          }
        }
    GRAPHQL

    context 'card event type' do
      let(:response) do
        query(query_string, variables: { card_id: card.id }, context:)
      end

      it 'should return the expected response' do
        expect(response.data['adminCardEvents']['cardEvents']).to eq(
          [
            {
              'id' => card_event.id.to_s,
              'amountInCents' => card_event.amount_in_cents,
              'currency' => 'USD',
              'merchantId' => card_event.merchant.id.to_s
            }
          ]
        )
      end
    end
  end
end
