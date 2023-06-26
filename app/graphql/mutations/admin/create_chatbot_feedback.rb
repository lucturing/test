module Mutations
  module Admin
    class CreateChatbotFeedback < BaseMutation
      argument :question, String, required: true
      argument :answer, String, required: true
      argument :preferred_answer, String, required: false
      argument :rating, Integer, required: true

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(question:, answer:, preferred_answer: nil, rating:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        ExternalApiLog.create(
          code: 'cx-chatbot-feedback',
          response_data: {
            question: question,
            answer: answer,
            preferred_answer: preferred_answer,
            rating: rating
          },
          status_code: rating,
          source: current_admin
        )

        return OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
