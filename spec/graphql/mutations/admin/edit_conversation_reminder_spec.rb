require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditConversationReminder do
  let(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let!(:conversation) do
    create(:conversation, helpdesk: true, code: ::Conversation::SUPPORT_CODE)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(
          subject.resolve(
            conversation_id: conversation.id,
            reminder_date: Date.today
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
      it 'with the reminder date arg passed in it updates the conversation reminder date' do
        expect(
          subject.resolve(
            conversation_id: conversation.id,
            reminder_date: Date.today
          )
        ).to eq OpenStruct.new(ok: true, errors: [])
        expect(conversation.reload.reminder_date).to eq Date.today
      end

      it 'unsets the reminder date if reminder date arg is not passed' do
        conversation.update(reminder_date: Date.tomorrow)
        expect(
          subject.resolve(conversation_id: conversation.id)
        ).to eq OpenStruct.new(ok: true, errors: [])
        expect(conversation.reload.reminder_date).to eq nil
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditConversationReminder($input: EditConversationReminderInput!) {
          adminEditConversationReminder(input: $input) {
            ok
            errors {
              path
              message
            }
        }
      }
      GRAPHQL

    context 'conversation type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              conversation_id: conversation.id,
              reminder_date: Date.tomorrow.to_s
            }
          },
          context: ctx
        )
      end

      it 'should return the expected response' do
        response_object = response.data['adminEditConversationReminder']
        expect(response_object['ok']).to eq true
        expect(response_object['errors']).to eq []
      end
    end
  end
end
