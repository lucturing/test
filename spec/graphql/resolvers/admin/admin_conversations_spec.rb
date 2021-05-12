require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Conversations do
  let!(:user) { create(:user) }
  let!(:user2) { create(:user) }
  let!(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:convo) do
    create(:conversation, helpdesk: true, code: Conversation::SUPPORT_CODE)
  end
  let!(:user_convo) { convo.user_conversations.create(user: user) }
  let!(:convo2) do
    create(:conversation, helpdesk: true, code: Conversation::SUPPORT_CODE)
  end
  let!(:user_convo2) { convo2.user_conversations.create(user: user2) }

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an error response' do
      expect(subject.resolve).to eq OpenStruct.new(
           conversations: Conversation.none,
           page_count: 1,
           unread_conversations: 0,
           in_progress_conversations: 0,
           waiting_on_cx: 0
         )
    end
  end

  context 'with an authenticated admin' do
    context 'with valid user id' do
      it 'returns all conversations associated with the user' do
        expect(subject.resolve(user_id: user.id)).to eq OpenStruct.new(
             conversations:
               user.conversations.where(
                 code: [
                   ::Conversation::SUPPORT_CODE,
                   ::Conversation::LOCKED_CODE,
                   ::Conversation::PRODUCT_CODE
                 ]
               ),
             page_count: 1,
             unread_conversations: 1,
             in_progress_conversations: 0,
             waiting_on_cx: 0
           )
      end

      it 'returns the expected response if no user is found' do
        expect(subject.resolve(user_id: '1111')).to eq OpenStruct.new(
             conversations: [],
             page_count: 1,
             unread_conversations: 0,
             in_progress_conversations: 0,
             waiting_on_cx: 0
           )
      end
    end

    it 'returns conversations with no filtering' do
      convo.update(assigned_admin_id: admin.id)
      expect(subject.resolve).to eq OpenStruct.new(
           conversations: [convo, convo2],
           page_count: 1,
           unread_conversations: 2,
           in_progress_conversations: 0,
           waiting_on_cx: 0
         )
    end

    it 'returns conversations with a filter of mine' do
      convo.update(assigned_admin_id: admin.id)
      expect(subject.resolve(filter: 'mine')).to eq OpenStruct.new(
           conversations: [convo],
           page_count: 1,
           unread_conversations: 2,
           in_progress_conversations: 0,
           waiting_on_cx: 0
         )
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query adminConversations($filter: String, $subFilter: String, $page: Int, $userId: ID) {
          adminConversations(filter: $filter, subFilter: $subFilter, page: $page, userId: $userId) {
            conversations {
              id
              users {
                id
              }
              comments {
                id
              }
            }
            pageCount
          }
        }
      GRAPHQL
    end

    context 'conversation type' do
      let(:response) { query(query_string, variables: {}, context: ctx) }

      it 'should return the expected response' do
        expect(
          response.data.dig('adminConversations', 'conversations')
        ).to match_array [
                      {
                        'id' => convo.id.to_s,
                        'users' => [{ 'id' => user.id.to_s }],
                        'comments' => []
                      },
                      {
                        'id' => convo2.id.to_s,
                        'users' => [{ 'id' => user2.id.to_s }],
                        'comments' => []
                      }
                    ]
      end
    end
  end
end
