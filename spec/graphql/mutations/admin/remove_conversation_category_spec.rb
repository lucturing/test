require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::RemoveConversationCategory do
  let(:admin) { create(:admin) }
  let!(:convo) { create(:conversation) }

  let(:ctx) { { current_admin: admin } }
  let!(:category) do
    create(
      :conversation_category,
      conversation_id: convo.id,
      name: 'Mobile check deposit'
    )
  end

  let!(:another_category) do
    create(
      :conversation_category,
      conversation_id: convo.id,
      name: 'Close account'
    )
  end

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an error response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(conversation_id: convo.id, category_id: category.id)
        ).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes admin], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      it 'deletes the conversation category' do
        expect(convo.conversation_categories.count).to eq(2)
        expect(another_category.persisted?).to eq true
        subject.resolve(
          conversation_id: convo.id,
          category_id: another_category.id
        )
        expect(ConversationCategory.find_by(id: another_category.id)).to eq nil
        expect(convo.conversation_categories.count).to eq(1)
      end

      it 'returns an error if the conversation cannot be found' do
        expect(
          subject.resolve(conversation_id: 1234, category_id: category.id)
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

      it 'returns an error if the category cannot be found' do
        expect(
          subject.resolve(conversation_id: convo.id, category_id: 1234)
        ).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes category], message: 'could not be found' }
             ]
           )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
    mutation adminDeleteConversationCategory($input: DeleteConversationCategoryInput!) {
      adminDeleteConversationCategory(input: $input) {
        ok
        errors {
          path
          message
        }
      }
    }
  GRAPHQL

    context 'success' do
      let!(:feature_request) do
        create(
          :conversation_category,
          conversation_id: convo.id,
          name: 'Feature request'
        )
      end

      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              conversation_id: convo.id,
              category_id: feature_request.id
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response', focus: true do
        subject.resolve(
          conversation_id: convo.id,
          category_id: feature_request.id
        )

        expect(
          response.data['adminDeleteConversationCategory']['ok']
        ).to eq true
      end
    end
  end
end
