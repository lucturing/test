require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateChatbotFeedback do
  let!(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:question) { 'what is my purpose?' }
  let(:answer) { 'To pass butter' }
  let(:preferred_answer) { 'To pass butter now.' }
  let(:rating) { 1 }

  context 'admin is not signed in' do
    let(:ctx) { {} }

    it 'returns an empty response' do
      expect(
        subject.resolve(
          question: question,
          answer: answer,
          preferred_answer: preferred_answer,
          rating: rating
        )
      ).to eq OpenStruct.new(
           ok: false,
           errors: [
             { path: %w[attributes admin], message: 'must be signed in' }
           ]
         )
    end
  end

  context 'with valid arguments' do
    it 'creates a log with expected params' do
      resp =
        subject.resolve(
          question: question,
          answer: answer,
          preferred_answer: preferred_answer,
          rating: rating
        )
      expect(
        subject.resolve(
          question: question,
          answer: answer,
          preferred_answer: preferred_answer,
          rating: rating
        )
      ).to eq OpenStruct.new(ok: true, errors: [])
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminCreateChatbotFeedback($input: CreateChatbotFeedbackInput!) {
          adminCreateChatbotFeedback(input: $input) {
            ok
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'on create' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              question: question,
              answer: answer,
              preferred_answer: preferred_answer,
              rating: rating
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminCreateChatbotFeedback']['errors']).to eq []
        expect(response.data['adminCreateChatbotFeedback']['ok']).to eq true
      end
    end
  end
end
