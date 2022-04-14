require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::PreviousConversations do
  let(:admin) { create(:admin) }
  let(:user) { create(:user) }
  let(:a_non_associated_user) { create(:user) }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let!(:first_convo) do
    create(:conversation, helpdesk: true, code: ::Conversation::SUPPORT_CODE)
  end

  let!(:first_user_convo) { first_convo.user_conversations.create(user: user) }

  let!(:second_convo) do
    create(:conversation, helpdesk: true, code: ::Conversation::SUPPORT_CODE)
  end

  let!(:second_user_convo) do
    second_convo.user_conversations.create(user: user)
  end

  let!(:non_associated_convo) do
    create(:conversation, helpdesk: true, code: ::Conversation::SUPPORT_CODE)
  end

  let!(:non_associated_user_convo) do
    non_associated_convo.user_conversations.create(user: a_non_associated_user)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns nil' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(user_id: user.id)
        ).to eq nil
      end
    end

    context 'with an authenticated admin' do
      it 'should return up to 3 other help desk conversations the user has or is participating in' do
        response = subject.resolve(user_id: user.id)
        expect(response).to eq [second_convo, first_convo]
        expect(response).to_not eq [
                                     second_convo,
                                     first_convo,
                                     non_associated_convo
                                   ]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminPreviousConversations($userId: ID!) {
          adminPreviousConversations(userId: $userId) {
            id
        }
      }
      GRAPHQL

    context 'conversation type' do
      let(:response) do
        query(query_string, variables: { userId: user.id }, context: ctx)
      end

      it 'should return the expected response' do
        convos = response.data['adminPreviousConversations']
        expect(convos).to eq(
          [{ 'id' => second_convo.id.to_s }, { 'id' => first_convo.id.to_s }]
        )
      end
    end
  end
end
