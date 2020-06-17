require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateComment do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:source) { create(:tran, account: account) }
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
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with an authenticated user' do
    describe 'for a transaction with no existing conversation or comments' do
      it 'returns an error if the source could not be found' do
        expect(
          subject.resolve(
            { source_id: '1234', source_type: 'Tran', body: 'a comment' }
          )
        ).to eq OpenStruct.new(
             comment: nil,
             errors: [
               {
                 path: %w[attributes sourceId],
                 message: 'could not be found for Tran'
               }
             ]
           )
      end

      it 'returns an error if the source cant be commented on by the user' do
        expect(source).to receive(:can_be_commented_on_by?).and_return false
        expect(Tran).to receive(:find_by).with(id: source.id).and_return source
        expect(
          subject.resolve(
            {
              source_id: source.id,
              source_type: source.class.to_s,
              body: 'a comment'
            }
          )
        ).to eq OpenStruct.new(
             comment: nil,
             errors: [
               {
                 path: %w[attributes sourceType],
                 message: 'is not eligible for comments'
               }
             ]
           )
      end

      context 'without a mention' do
        it 'creates a new conversation and associated comment' do
          response =
            subject.resolve(
              {
                source_id: source.id,
                source_type: source.class.to_s,
                body: 'a comment',
                user_ids: [user.id, user.partner.id]
              }
            )
          expect(response.errors).to eq []
          expect(response.comment.id).to_not eq nil
          expect(response.comment.body).to eq 'a comment'
          expect(response.comment.creator).to eq user
          expect(response.comment.conversation.chat_enabled).to eq false
          expect(response.comment.conversation.user_ids).to eq [
               user.id,
               partner.id
             ]
        end
      end

      context 'with a mention' do
        it 'creates a new conversation and associated comment' do
          response =
            subject.resolve(
              {
                source_id: source.id,
                source_type: source.class.to_s,
                body: "what is this @#{partner.first_name}",
                user_ids: [user.id, user.partner.id]
              }
            )
          expect(response.errors).to eq []
          expect(response.comment.id).to_not eq nil
          expect(response.comment.creator).to eq user
          expect(response.comment.body).to eq "what is this @#{
               partner.first_name
             }"
          expect(response.comment.conversation.chat_enabled).to eq true
          expect(response.comment.conversation.user_ids).to eq [
               user.id,
               partner.id
             ]
        end
      end
    end

    describe 'for a source with an existing conversation, but no provided conversation_id' do
      let!(:conversation) { create(:conversation, source: source) }
      let!(:user_conversation) do
        conversation.user_conversations.create(user: user)
      end
      let!(:partner_conversation) do
        conversation.user_conversations.create(user: partner)
      end

      it 'creates a comment for the existing conversation' do
        expect(conversation.comments.count).to eq 0
        response =
          subject.resolve(
            {
              source_id: source.id,
              source_type: source.class.to_s,
              body: "what is this @#{partner.first_name}"
            }
          )
        expect(conversation.reload.comments.count).to eq 1
      end

      it 'updates the chat_enabled setting if the body contains a mention' do
        expect(conversation.chat_enabled).to eq false
        subject.resolve(
          {
            source_id: source.id,
            source_type: source.class.to_s,
            body: "what is this @#{partner.first_name}"
          }
        )
        expect(conversation.reload.chat_enabled).to eq true
      end
    end

    describe 'for a source with an existing conversation, but a provided conversation_id' do
      let!(:conversation) { create(:conversation, source: source) }
      let!(:user_conversation) do
        conversation.user_conversations.create(user: user)
      end
      let!(:partner_conversation) do
        conversation.user_conversations.create(user: partner)
      end

      it 'creates a comment for the existing conversation' do
        expect(conversation.comments.count).to eq 0
        response =
          subject.resolve(
            {
              source_id: source.id,
              source_type: source.class.to_s,
              body: "what is this @#{partner.first_name}",
              conversation_id: conversation.id
            }
          )
        expect(conversation.reload.comments.count).to eq 1
      end

      it 'updates the chat_enabled setting if the body contains a mention' do
        expect(conversation.chat_enabled).to eq false
        response =
          subject.resolve(
            {
              source_id: source.id,
              source_type: source.class.to_s,
              body: "what is this @#{partner.first_name}",
              conversation_id: conversation.id
            }
          )
        expect(conversation.reload.chat_enabled).to eq true
      end

      it 'undeletes the user conversation if one of the users has deleted it' do
        partner_conversation.update(deleted_at: Time.now.utc)
        subject.resolve(
          {
            source_id: source.id,
            source_type: source.class.to_s,
            body: "what is this @#{partner.first_name}",
            conversation_id: conversation.id
          }
        )
        expect(partner_conversation.reload.deleted_at).to eq nil
      end
    end

    describe 'for an existing conversation with no provided source' do
      let!(:conversation) { create(:conversation, source: source) }
      let!(:user_conversation) do
        conversation.user_conversations.create(user: user)
      end
      let!(:partner_conversation) do
        conversation.user_conversations.create(user: partner)
      end

      it 'creates the comment for the provided conversation' do
        expect(conversation.comments.count).to eq 0
        response =
          subject.resolve(
            {
              source_id: source.id,
              source_type: source.class.to_s,
              body: "what is this @#{partner.first_name}",
              conversation_id: conversation.id
            }
          )
        expect(conversation.reload.comments.count).to eq 1
        expect(response.comment.conversation.id).to eq conversation.id
      end

      it 'returns an error if the user is not part of the passed conversation' do
        response =
          described_class.new(
            object: nil, context: { current_user: create(:user) }, field: nil
          ).resolve(
            {
              body: "what is this @#{partner.first_name}",
              conversation_id: conversation.id
            }
          )
        expect(response.comment).to eq nil
        expect(response.errors).to eq(
          [
            {
              path: %w[attributes user],
              message: 'cannot participate in the conversation'
            }
          ]
        )
        expect(conversation.reload.comments.count).to eq 0
      end

      it 'undeletes the user conversation if one of the users has deleted it' do
        partner_conversation.update(deleted_at: Time.now.utc)
        subject.resolve(
          {
            body: "what is this @#{partner.first_name}",
            conversation_id: conversation.id
          }
        )
        expect(partner_conversation.reload.deleted_at).to eq nil
      end
    end

    describe 'when no source or conversation is provided' do
      it 'creates a new conversation and the comment' do
        response = subject.resolve({ body: 'hi' })
        expect(response.errors).to eq []
        expect(response.comment.body).to eq 'hi'
        expect(response.comment.conversation.subject).to eq 'Hey...'
        expect(response.comment.conversation.chat_enabled).to eq true
        expect(response.comment.conversation.helpdesk).to eq false
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation createComment($input: CreateCommentInput!) {
          createComment(input: $input) {
            comment {
              id
              body
              conversation {
                id
                sourceId
                sourceType
              }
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
          variables: {
            input: {
              source_id: source.id,
              source_type: source.class.to_s,
              body: 'new name'
            }
          },
          context: { current_user: user }
        )
      end

      it 'should return the expected response' do
        expect { response }.to change(Comment, :count).by(1)
        expect(response.data['errors']).to eq nil
        expect(response.data['createComment']['comment']['id']).to_not eq nil
        expect(
          response.data['createComment']['comment']['body']
        ).to eq 'new name'
        expect(
          response.data.dig(
            'createComment',
            'comment',
            'conversation',
            'sourceId'
          )
        ).to eq source.id.to_s
        expect(
          response.data.dig(
            'createComment',
            'comment',
            'conversation',
            'sourceType'
          )
        ).to eq source.class.to_s
      end
    end
  end
end
