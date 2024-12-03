require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreatePersonApplicationConversation do
  let(:doc_req) do
    create :documentation_request,
           requested_documents: ['**A picture of your dog**']
  end
  let!(:account_application) do
    create :account_application, person_applications: [person_application]
  end
  let(:person_application) { doc_req.source }
  let(:user) { person_application.user }

  let(:ctx) { { current_user: person_application.user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:category) { create :conversation_category, name: 'Manual Review' }

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(person_application_id: person_application.id)).to eq OpenStruct.new(
          conversation: nil,
          errors: [
            path: %w[attributes user],
            message: 'must be signed in'
          ]
        )
      end
    end

    context 'with a logged in user' do
      context 'person application does not exist' do
        it 'returns an error response' do
          expect(subject.resolve(person_application_id: 0)).to eq OpenStruct.new(
            conversation: nil,
            errors: [
              path: %w[attributes personApplicationId],
              message: 'could not be found'
            ]
          )
        end
      end
      context 'person application does not belong to user' do
        let!(:other_person_application) { create :person_application }

        it 'returns an error response' do
          expect(subject.resolve(person_application_id: other_person_application.id)).to eq OpenStruct.new(
            conversation: nil,
            errors: [
              path: %w[attributes personApplicationId],
              message: 'could not be found'
            ]
          )
        end
      end
      context 'person application does not have a documentation request' do
        let(:person_application) { create :person_application }

        it 'returns an error response' do
          expect(subject.resolve(person_application_id: person_application.id)).to eq OpenStruct.new(
            conversation: nil,
            errors: [
              path: %w[attributes personApplicationId],
              message: 'does not have a documentation request'
            ]
          )
        end
      end

      context 'documentation request already has a conversation' do
        let!(:conversation) do
          create :conversation,
                 source: doc_req,
                 subject: 'Manual Review'
        end

        it 'returns the conversation' do
          expect(subject.resolve(person_application_id: person_application.id)).to eq OpenStruct.new(
            conversation:,
            errors: nil
          )
        end
      end

      it 'issues a new conversation' do
        expect do
          subject.resolve(person_application_id: person_application.id)
        end.to(
          change do
            user.conversations.count
          end.by(1)
        )
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createPersonApplicationConversation($input: CreatePersonApplicationConversationInput!) {
        createPersonApplicationConversation(input: $input) {
          conversation {
            id
          }

          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            person_application_id: person_application.id
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      puts response.inspect if response.errors.present?

      expect(
        response.data.dig(
          'createPersonApplicationConversation',
          'conversation',
          'id'
        )
      ).to be_present
    end
  end
end
