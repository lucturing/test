require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::AddConversationCategory do
  let(:admin) { create(:admin) }
  let!(:convo) { create(:conversation) }

  let!(:conversation_category) do
    create(:conversation_category, name: 'Mobile check deposit')
  end

  let!(:convo_category) do
    create(
      :convo_category,
      conversation_id: convo.id,
      conversation_category_id: conversation_category.id
    )
  end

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
      it 'appends the conversation_id to the conversation category with a correlating name' do
        expect(conversation_category.conversation_id).to eq nil
        expect(resolve).to eq OpenStruct.new(ok: true, errors: [])
        expect(conversation_category.reload.conversation_id).to eq convo.id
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
    mutation adminAddConversationCategory($input: AddConversationCategoryInput!) {
      adminAddConversationCategory(input: $input) {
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

        expect(response.data['adminAddConversationCategory']['ok']).to eq true
        expect(response.data['adminAddConversationCategory']['errors']).to eq []
        expect(conversation_category.reload.conversation_id).to eq convo.id
      end
    end
  end
end
