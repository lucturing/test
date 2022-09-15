require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Conversations do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:convo) { create(:conversation, is_welcome: true) }
  let!(:user_convo) { convo.user_conversations.create(user: user) }
  let!(:deleted_convo) { create(:conversation) }
  let!(:deleted_user_convo) do
    deleted_convo.user_conversations.create(
      user: user,
      deleted_at: Time.now.utc
    )
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve).to eq Conversation.none
    end
  end

  context 'with an authenticated user' do
    context 'without including deleted convos' do
      it 'returns conversations for the current user' do
        expect(subject.resolve).to eq [convo]
      end
    end

    context 'while including deleted convos' do
      it 'returns all conversations for the current user' do
        expect(subject.resolve(include_deleted: true)).to match_array [
                      convo,
                      deleted_convo
                    ]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query conversations {
          conversations {
            id
            chatEnabled
            sourceType
            sourceId
            isWelcome
            comments {
              id
              format
              asset {
                url
                type
              }
              creatorAvatarUrl
            }
          }
        }
      GRAPHQL

    context 'conversation type' do
      let(:response) { query(query_string, variables: {}, context: ctx) }
      let!(:text_comment) do
        create :comment, conversation: convo, creator: user, body: 'hi'
      end
      let!(:link_comment) do
        create :comment,
               conversation: convo,
               creator: user,
               body: 'hi',
               link_target: 'somewhere.com'
      end
      let!(:image_comment) do
        create :comment,
               conversation: convo,
               creator: user,
               asset_type: 'image',
               asset_key: 'cool.png'
      end

      it 'should return the expected response' do
        expect(response.data['conversations']).to eq [
             {
               'id' => convo.id.to_s,
               'chatEnabled' => convo.chat_enabled,
               'sourceType' => convo.source_type,
               'sourceId' => convo.source_id,
               'isWelcome' => true,
               'comments' => [
                 {
                   'asset' => {
                     'type' => 'image',
                     'url' => image_comment.asset_url
                   },
                   'format' => 'asset',
                   'id' => image_comment.id.to_s,
                   'creatorAvatarUrl' => nil
                 },
                 {
                   'asset' => {
                     'type' => nil,
                     'url' => nil
                   },
                   'format' => 'link',
                   'id' => link_comment.id.to_s,
                   'creatorAvatarUrl' => nil
                 },
                 {
                   'asset' => {
                     'type' => nil,
                     'url' => nil
                   },
                   'format' => 'text',
                   'id' => text_comment.id.to_s,
                   'creatorAvatarUrl' => nil
                 }
               ]
             }
           ]
      end
    end
  end
end
