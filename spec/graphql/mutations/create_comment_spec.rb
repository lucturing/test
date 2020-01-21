require 'rails_helper'

describe Mutations::CreateComment do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:relationship) { Relationship.create_couple(user: user, partner: partner) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:source) { create(:tran, account: create(:account, user: user)) }
  let(:args) do
    {
      source_id: source.id,
      source_type: source.class.to_s,
      body: 'This is my comment!'
    }
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(args)).to eq OpenStruct.new(
        comment: nil,
        errors: [{
          path: ['attributes', 'user'],
          message: 'must be signed in'
        }]
      )
    end
  end

  context 'with an authenticated user' do
    describe 'for a transaction with no existing conversation or comments' do
      it 'returns an error if the source could not be found' do
        expect(subject.resolve({
          source_id: '1234',
          source_type: 'Tran',
          body: 'a comment'
        })).to eq OpenStruct.new(
          comment: nil,
          errors: [{
            path: ['attributes', 'sourceId'],
            message: 'could not be found for Tran'
          }]
        )
      end

      it 'returns an error if the source cant be commented on by the user' do
        expect(source).to receive(:can_be_commented_on_by?).and_return false
        expect(Tran).to receive(:find_by).with(id: source.id).and_return source
        expect(subject.resolve({
          source_id: source.id,
          source_type: source.class.to_s,
          body: 'a comment'
        })).to eq OpenStruct.new(
          comment: nil,
          errors: [{
            path: ['attributes', 'sourceType'],
            message: 'is not eligible for comments'
          }]
        )
      end

      context 'without a mention' do
        it 'creates a new conversation and associated comment' do
          response = subject.resolve({
            source_id: source.id,
            source_type: source.class.to_s,
            body: 'a comment'
          })
          expect(response.errors).to eq []
          expect(response.comment.id).to_not eq nil
          expect(response.comment.body).to eq 'a comment'
          expect(response.comment.creator).to eq user
          expect(response.comment.conversation.chat_enabled).to eq false
          expect(response.comment.conversation.user_ids).to eq [user.id, partner.id].map(&:to_s)
        end
      end

      context 'with a mention' do
        it 'creates a new conversation and associated comment' do
          response = subject.resolve({
            source_id: source.id,
            source_type: source.class.to_s,
            body: "what is this @#{partner.first_name}"
          })
          expect(response.errors).to eq []
          expect(response.comment.id).to_not eq nil
          expect(response.comment.creator).to eq user
          expect(response.comment.body).to eq "what is this @#{partner.first_name}"
          expect(response.comment.conversation.chat_enabled).to eq true
          expect(response.comment.conversation.user_ids).to eq [user.id, partner.id].map(&:to_s)
        end
      end
    end

    describe 'for a source with an existing conversation, but no provided conversation_id' do
      let!(:conversation) { create(:conversation, source: source, user_ids: [user.id, partner.id]) }

      it 'creates a comment for the existing conversation' do
        expect(conversation.comments.count).to eq 0
        response = subject.resolve({
          source_id: source.id,
          source_type: source.class.to_s,
          body: "what is this @#{partner.first_name}"
        })
        expect(conversation.reload.comments.count).to eq 1
      end

      it 'updates the chat_enabled setting if the body contains a mention' do
        expect(conversation.chat_enabled).to eq false
        subject.resolve({
          source_id: source.id,
          source_type: source.class.to_s,
          body: "what is this @#{partner.first_name}"
        })
        expect(conversation.reload.chat_enabled).to eq true
      end
    end

    describe 'for a source with an existing conversation, but a provided conversation_id' do
      let!(:conversation) { create(:conversation, source: source, user_ids: [user.id, partner.id]) }

      it 'creates a comment for the existing conversation' do
        expect(conversation.comments.count).to eq 0
        response = subject.resolve({
          source_id: source.id,
          source_type: source.class.to_s,
          body: "what is this @#{partner.first_name}",
          conversation_id: conversation.id
        })
        expect(conversation.reload.comments.count).to eq 1
      end

      it 'updates the chat_enabled setting if the body contains a mention' do
        expect(conversation.chat_enabled).to eq false
        subject.resolve({
          source_id: source.id,
          source_type: source.class.to_s,
          body: "what is this @#{partner.first_name}",
          conversation_id: conversation.id
        })
        expect(conversation.reload.chat_enabled).to eq true
      end
    end

    describe 'for an existing conversation with no provided source' do
      let!(:conversation) { create(:conversation, source: source, user_ids: [user.id, partner.id]) }

      it 'creates the comment for the provided conversation' do
        expect(conversation.comments.count).to eq 0
        response = subject.resolve({
          source_id: source.id,
          source_type: source.class.to_s,
          body: "what is this @#{partner.first_name}",
          conversation_id: conversation.id
        })
        expect(conversation.reload.comments.count).to eq 1
        expect(response.comment.conversation.id).to eq conversation.id
      end

      it 'returns an error if the user is not part of the passed conversation' do
        conversation.update(user_ids: [20,30])
        response = subject.resolve({
          body: "what is this @#{partner.first_name}",
          conversation_id: conversation.id
        })
        expect(response.comment).to eq nil
        expect(response.errors).to eq([{
          path: ['attributes', 'user'],
          message: 'cannot participate in the conversation'
        }])
        expect(conversation.reload.comments.count).to eq 0
      end
    end

    describe 'when no source or conversation is provided' do

      it 'returns an error' do
        expect(
          subject.resolve({
            body: 'hi'
          })
        ).to eq OpenStruct.new(
          comment: nil,
          errors: [{
            path: ['attributes', 'conversationId'],
            message: 'must be present'
          }]
        )
      end
    end
  end
end
