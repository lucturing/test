require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::DeleteConversationCategory do
  let(:admin) { create(:admin) }
  let!(:convo) { create(:conversation) }

  let(:ctx) { { current_admin: admin } }

  let!(:mobile_check_deposit) do
    create(:conversation_category, name: 'Mobile check deposit')
  end

  let!(:feature_request) do
    create(:conversation_category, name: 'Feature request')
  end

  let!(:ccc) do
    create(
      :conversation_category_conversation,
      conversation_id: convo.id,
      conversation_category_id: mobile_check_deposit.id
    )
  end

  let!(:ccc2) do
    create(
      :conversation_category_conversation,
      conversation_id: convo.id,
      conversation_category_id: feature_request.id
    )
  end

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an error response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(
              conversation_id: convo.id,
              category_id: mobile_check_deposit.id
            )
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
        expect(ccc.persisted?).to eq true
        subject.resolve(
          conversation_id: convo.id,
          category_id: mobile_check_deposit.id
        )
        expect(ConversationCategoryConversation.find_by(id: ccc.id)).to eq nil
      end

      it 'returns an error if the conversation cannot be found' do
        expect(
          subject.resolve(
            conversation_id: 1234,
            category_id: mobile_check_deposit.id
          )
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

      it 'should return the expected response' do
        expect(
          response.data['adminDeleteConversationCategory']['ok']
        ).to eq true
        expect(
          response.data['adminDeleteConversationCategory']['errors']
        ).to eq []
      end
    end
  end
end
