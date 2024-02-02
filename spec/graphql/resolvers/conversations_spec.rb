require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Conversations do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:convo) { create(:conversation, is_welcome: true) }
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
    let(:ctx) { { current_user: user } }
    let!(:user_convo) { convo.user_conversations.create(user: user) }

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
            users {
              id
              avatarColor
              firstName
            }
            comments {
              id
              format
              asset {
                url
                type
              }
              creatorAvatarUrl
              creator {
                id
                avatarColor
                firstName
              }
            }
          }
        }
      GRAPHQL

    context 'conversation type' do
      let(:response) { query(query_string, variables: {}, context: ctx) }

      context 'welcome conversation' do
        let(:ctx) { { current_user: user } }
        let!(:user_convo) { convo.user_conversations.create(user: user) }
        let!(:other_user) { create(:user) }
        let!(:other_user_convo) do
          convo.user_conversations.create(user: other_user)
        end
        let!(:text_comment) do
          create :comment, conversation: convo, creator: other_user, body: 'hi'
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
          puts response.inspect if response.errors.present?

          expect(response.data['conversations']).to eq [
               {
                 'id' => convo.id.to_s,
                 'chatEnabled' => convo.chat_enabled,
                 'sourceType' => convo.source_type,
                 'sourceId' => convo.source_id,
                 'isWelcome' => true,
                 'comments' => [
                   {
                     'creator' => {
                       'avatarColor' => Types::UserType::AVATAR_COLORS[:P1],
                       'id' => user.id.to_s,
                       'firstName' => user.first_name
                     },
                     'asset' => {
                       'type' => 'image',
                       'url' => image_comment.asset_url
                     },
                     'format' => 'asset',
                     'id' => image_comment.id.to_s,
                     'creatorAvatarUrl' => nil
                   },
                   {
                     'creator' => {
                       'avatarColor' => Types::UserType::AVATAR_COLORS[:P1],
                       'id' => user.id.to_s,
                       'firstName' => user.first_name
                     },
                     'asset' => {
                       'type' => nil,
                       'url' => nil
                     },
                     'format' => 'link',
                     'id' => link_comment.id.to_s,
                     'creatorAvatarUrl' => nil
                   },
                   {
                     'creator' => {
                       'avatarColor' => Types::UserType::AVATAR_COLORS[:P2],
                       'id' => other_user.id.to_s,
                       'firstName' => other_user.first_name
                     },
                     'asset' => {
                       'type' => nil,
                       'url' => nil
                     },
                     'format' => 'text',
                     'id' => text_comment.id.to_s,
                     'creatorAvatarUrl' => nil
                   }
                 ],
                 'users' => [
                   {
                     'avatarColor' => Types::UserType::AVATAR_COLORS[:P1],
                     'id' => user.id.to_s,
                     'firstName' => user.first_name
                   },
                   {
                     'avatarColor' => Types::UserType::AVATAR_COLORS[:P2],
                     'id' => other_user.id.to_s,
                     'firstName' => other_user.first_name
                   }
                 ]
               }
             ]
        end
      end

      context 'when a conversation involves users from multiple accounts' do
        let(:ctx) { { current_user: p1 } }

        let!(:p1) { create(:user, first_name: 'P1') }
        let!(:p2) { create(:user, first_name: 'P2') }
        let!(:p3) { create(:user, first_name: 'P3') }
        let!(:p4) { create(:user, first_name: 'P4') }

        let!(:joint_account) { create(:account, owners: [p1, p2]) }
        let!(:personal_account) { create(:account, owners: [p2]) }
        let!(:family_account) { create(:account, owners: [p1, p2, p3, p4]) }

        let(:convo) do
          create(:conversation, team: nil, participants: [p1, p2, p3, p4])
        end
        let!(:comment1) do
          create :comment,
                 conversation: convo,
                 creator: p4,
                 body: 'mom i want macaroni'
        end
        let!(:comment2) do
          create :comment,
                 conversation: convo,
                 creator: p3,
                 body: 'i want macaroni too'
        end
        let!(:comment3) do
          create :comment,
                 conversation: convo,
                 creator: p2,
                 body: 'i want macaroni three'
        end
        let!(:comment4) do
          create :comment,
                 conversation: convo,
                 creator: p1,
                 body: 'i want macaroni four'
        end

        it 'should return the expected response' do
          expect(response.data['conversations']).to(
            eq [
                 {
                   'id' => convo.id.to_s,
                   'chatEnabled' => convo.chat_enabled,
                   'sourceType' => convo.source_type,
                   'sourceId' => convo.source_id,
                   'isWelcome' => false,
                   'comments' => [
                     {
                       'creator' => {
                         'avatarColor' => Types::UserType::AVATAR_COLORS[:P1],
                         'id' => p1.id.to_s,
                         'firstName' => p1.first_name
                       },
                       'asset' => {
                         'type' => nil,
                         'url' => nil
                       },
                       'format' => 'text',
                       'id' => comment4.id.to_s,
                       'creatorAvatarUrl' => nil
                     },
                     {
                       'creator' => {
                         'avatarColor' => Types::UserType::AVATAR_COLORS[:P2],
                         'id' => p2.id.to_s,
                         'firstName' => p2.first_name
                       },
                       'asset' => {
                         'type' => nil,
                         'url' => nil
                       },
                       'format' => 'text',
                       'id' => comment3.id.to_s,
                       'creatorAvatarUrl' => nil
                     },
                     {
                       'creator' => {
                         'avatarColor' => Types::UserType::AVATAR_COLORS[:P3],
                         'id' => p3.id.to_s,
                         'firstName' => p3.first_name
                       },
                       'asset' => {
                         'type' => nil,
                         'url' => nil
                       },
                       'format' => 'text',
                       'id' => comment2.id.to_s,
                       'creatorAvatarUrl' => nil
                     },
                     {
                       'creator' => {
                         'avatarColor' => Types::UserType::AVATAR_COLORS[:P4],
                         'id' => p4.id.to_s,
                         'firstName' => p4.first_name
                       },
                       'asset' => {
                         'type' => nil,
                         'url' => nil
                       },
                       'format' => 'text',
                       'id' => comment1.id.to_s,
                       'creatorAvatarUrl' => nil
                     }
                   ],
                   'users' => [
                     {
                       'avatarColor' => Types::UserType::AVATAR_COLORS[:P1],
                       'firstName' => p1.first_name,
                       'id' => p1.id.to_s
                     },
                     {
                       'avatarColor' => Types::UserType::AVATAR_COLORS[:P2],
                       'firstName' => p2.first_name,
                       'id' => p2.id.to_s
                     },
                     {
                       'avatarColor' => Types::UserType::AVATAR_COLORS[:P3],
                       'firstName' => p3.first_name,
                       'id' => p3.id.to_s
                     },
                     {
                       'avatarColor' => Types::UserType::AVATAR_COLORS[:P4],
                       'firstName' => p4.first_name,
                       'id' => p4.id.to_s
                     }
                   ]
                 }
               ]
          )
        end
      end
    end
  end
end
