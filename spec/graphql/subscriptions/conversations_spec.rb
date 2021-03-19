require 'rails_helper'
include GraphQL::TestHelpers

describe Subscriptions::Conversations do
  let(:user) { create :user }
  let!(:convo) do
    create :conversation,
           user_conversations: [create(:user_conversation, user: user)]
  end
  let!(:deleted_convo) do
    create :conversation,
           user_conversations: [
             create(:user_conversation, deleted_at: Time.current, user: user)
           ]
  end

  describe '.subscribe' do
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'with an authenticated user' do
      let(:ctx) { { current_user: user } }

      it 'excludes deleted conversations by default' do
        expect(subject.subscribe).to contain_exactly(convo)
      end

      it 'includes deleted conversations when specified' do
        expect(subject.subscribe(include_deleted: true)).to contain_exactly(
          convo,
          deleted_convo
        )
      end
    end

    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty array' do
        expect(subject.subscribe(include_deleted: true)).to be_empty
      end
    end
  end

  describe '.update' do
    let(:subscription_update) { true }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'with an authenticated user' do
      let(:ctx) { { current_user: user } }

      it 'excludes deleted conversations by default' do
        expect(subject.update).to contain_exactly(convo)
      end

      it 'includes deleted conversations when specified' do
        expect(subject.update(include_deleted: true)).to contain_exactly(
          convo,
          deleted_convo
        )
      end
    end

    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty array' do
        expect(subject.update(include_deleted: true)).to be_empty
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
      subscription conversations {
        conversations {
          id
          chatEnabled
          comments {
            id
            body
          }
        }
      }
      GRAPHQL
    end

    let(:ctx) do
      { current_user: user, channel: MockActionCable::MockChannel.new }
    end

    let(:response) { query(query_string, variables: {}, context: ctx) }

    before { MockActionCable.clear_mocks }

    it 'should return the expected response' do
      expect(response.data).to eq (
           {
             'conversations' => [
               {
                 'id' => convo.id.to_s, 'chatEnabled' => false, 'comments' => []
               }
             ]
           }
         )
    end
  end
end
