module Mutations
  module Admin
    class CreateChatbotFeedback < BaseMutation
      argument :initial_prompt, String, required: false
      argument :question, String, required: true
      argument :answer, String, required: true
      argument :preferred_answer, String, required: false
      argument :rating, Integer, required: true
      argument :llm_source, String, required: false
      argument :llm_model, String, required: false
      argument :temperature, Integer, required: false
      argument :max_context, Integer, required: false
      argument :max_tokens, Integer, required: false
      argument :max_single_embedding_tokens, Integer, required: :false
      argument :top_p, Integer, required: false
      argument :frequency_penalty, Integer, required: false
      argument :presence_penalty, Integer, required: false
      argument :embeddings_creation_model, String, required: false
      argument :embeddings_version, String, required: false
      argument :cx_feedback_text, String, required: false

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        initial_prompt: nil,
        question:,
        answer:,
        preferred_answer: nil,
        rating:,
        llm_source: nil,
        llm_model: nil,
        temperature: nil,
        max_context: nil,
        max_tokens: nil,
        max_single_embedding_tokens: nil,
        top_p: nil,
        frequency_penalty: nil,
        presence_penalty: nil,
        embeddings_creation_model: nil,
        embeddings_version: nil,
        cx_feedback_text: nil
      )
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
            initial_prompt: initial_prompt,
            question: question,
            llm_answer: answer,
            preferred_answer: preferred_answer,
            rating: rating,
            llm_source: llm_source,
            llm_model: llm_model,
            temperature: temperature,
            max_context: max_context,
            max_tokens: max_tokens,
            max_single_embedding_tokens: max_single_embedding_tokens,
            top_p: top_p,
            frequency_penalty: frequency_penalty,
            presence_penalty: presence_penalty,
            embeddings_creation_model: embeddings_creation_model,
            embeddings_version: embeddings_version,
            cx_feedback_text: cx_feedback_text
          },
          status_code: rating,
          source: current_admin
        )

        return OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
