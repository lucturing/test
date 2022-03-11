require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateConversationCategory do
  let(:admin) { create(:admin) }
  let!(:convo) { create(:conversation) }

  let(:ctx) { { current_admin: admin } }
  let(:category_name) { 'Mobile check deposit' }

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
      it 'creates a conversation category' do
        expect(ConversationCategory).to receive(:create)
          .with({ conversation_id: convo.id, name: category_name })
          .and_call_original
        expect(resolve).to eq OpenStruct.new(ok: true, errors: [])
        expect(convo.conversation_categories.count).to eq(1)
      end

      it 'returns an error if name is not on the list' do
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

      it 'returns an error if the conversation cannot be found' do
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
        resolve

        expect(
          response.data['adminCreateConversationCategory']['ok']
        ).to eq true
        expect(
          response.data['adminCreateConversationCategory']['errors']
        ).to eq []
        convo_categories = convo.conversation_categories.reload
        expect(convo_categories.first.name).to eq category_name
      end
    end
  end
end
