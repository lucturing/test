require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::RemoveConversationCategory do
  let(:admin) { create(:admin) }
  let!(:convo) { create(:conversation) }

  let(:ctx) { { current_admin: admin } }
  let!(:mobile_check_deposit) do
    create(
      :conversation_category,
      conversation_id: convo.id,
      name: 'Mobile check deposit'
    )
  end

  let!(:close_account) do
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
      it 'removes the conversation category from the conversation' do
        expect(close_account.conversation_id).to eq convo.id
        subject.resolve(
          conversation_id: convo.id,
          category_id: close_account.id
        )
        expect(close_account.reload.conversation_id).to eq nil
      end

      # it 'returns an error if the conversation cannot be found' do
      #   expect(
      #     subject.resolve(
      #       conversation_id: 1234,
      #       category_id: mobile_check_deposit.id
      #     )
      #   ).to eq OpenStruct.new(
      #        ok: false,
      #        errors: [
      #          {
      #            path: %w[attributes conversation],
      #            message: 'could not be found'
      #          }
      #        ]
      #      )
      # end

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
    mutation adminRemoveConversationCategory($input: RemoveConversationCategoryInput!) {
      adminRemoveConversationCategory(input: $input) {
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
        expect(
          response.data['adminRemoveConversationCategory']['ok']
        ).to eq true
      end
    end
  end
end
