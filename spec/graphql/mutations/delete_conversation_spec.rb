require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteConversation do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:relationship) { Relationship.create_couple(user: user, partner: partner) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:convo) { create(:conversation) }
  let!(:user_convo) { create(:user_conversation, conversation: convo, user: user) }
  let!(:partner_convo) { create(:user_conversation, conversation: convo, user: partner) }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: convo.id)).to eq OpenStruct.new(
        errors: [{
          path: ['attributes', 'user'],
          message: 'must be signed in'
        }],
        conversation: nil
      )
    end
  end

  context 'with an authenticated user' do
    it 'soft deletes the convo for the user, but not their partner' do
      expect(user_convo.deleted_at).to eq nil
      expect(partner_convo.deleted_at).to eq nil
      subject.resolve(id: convo.id)
      expect(user_convo.reload.deleted_at).to_not eq nil
      expect(partner_convo.reload.deleted_at).to eq nil
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation deleteConversation($input: DeleteConversationInput!) {
          deleteConversation(input: $input) {
            conversation {
              id
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL
    end

    context 'transaction type' do
      let(:response) do
        mutation(
          query_string,
          variables: { input: { id: convo.id } },
          context: { current_user: user }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
        expect(response.data['deleteConversation']['conversation']['id']).to eq convo.id.to_s
      end
    end
  end
end
