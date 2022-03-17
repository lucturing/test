require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateConversationCategory do
  let(:admin) { create(:admin) }
  let!(:convo) { create(:conversation) }

  let!(:conversation_category) do
    create(:conversation_category, name: 'Mobile check deposit')
  end

  let(:ctx) { { current_admin: admin } }
  let(:category_name) { 'Mobile check deposit' }

  let!(:existing_category) do
    create(:conversation_category, name: 'Fraud lock')
  end

  let!(:ccc) do
    create(
      :conversation_category_conversation,
      conversation_id: convo.id,
      conversation_category_id: existing_category.id
    )
  end

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:resolve) do
    subject.resolve(conversation_id: convo.id, name: category_name)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an error response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(conversation_id: convo.id, name: category_name)
        ).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes admin], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      it 'creates a new conversation category' do
        expect(ConversationCategoryConversation).to receive(:create)
          .with(
            conversation_id: convo.id,
            conversation_category_id: conversation_category.id
          )
          .and_call_original
        expect(resolve).to eq OpenStruct.new(ok: true, errors: [])
      end

      it 'returns an error if the conversation cannot be found' do
        expect(ConversationCategoryConversation).to_not receive(:create)
        expect(
          subject.resolve(conversation_id: 1234, name: category_name)
        ).to eq OpenStruct.new(
             ok: false,
             errors: [
               {
                 path: %w[attributes conversation],
                 message: 'could not be found'
               }
             ]
           )
      end

      it 'returns an error if an existing category with the same name already exists' do
        expect(ConversationCategoryConversation).to_not receive(:create)
        expect(
          subject.resolve(
            conversation_id: convo.id,
            name: existing_category.name
          )
        ).to eq OpenStruct.new(
             ok: false,
             errors: [
               {
                 path: %w[attributes category],
                 message: 'already exists for this conversation'
               }
             ]
           )
      end

      it 'returns an error if name is not on the list' do
        expect(ConversationCategoryConversation).to_not receive(:create)
        expect(
          subject.resolve(conversation_id: convo.id, name: 'spaghettt')
        ).to eq OpenStruct.new(
             ok: false,
             errors: [
               {
                 path: %w[attributes name],
                 message: 'is not part of approved names list'
               }
             ]
           )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
    mutation adminCreateConversationCategory($input: CreateConversationCategoryInput!) {
      adminCreateConversationCategory(input: $input) {
        ok
        errors {
          path
          message
        }
      }
    }
  GRAPHQL

    context 'success' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              conversation_id: convo.id,
              name: category_name
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        expect(
          response.data['adminCreateConversationCategory']['ok']
        ).to eq true
        expect(
          response.data['adminCreateConversationCategory']['errors']
        ).to eq []
        expect(convo.reload.conversation_category_conversations.count).to eq(2)
      end
    end
  end
end
