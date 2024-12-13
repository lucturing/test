module Mutations
  class CreatePersonApplicationConversation < BaseMutation
    description 'Creates a comment and its conversation'

    argument :person_application_id,
             ID,
             required: true,
             description:
               'The ID of the person application that this conversation is for'

    field :conversation, Types::ConversationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(person_application_id:)
      unless current_user
        return(
          OpenStruct.new(
            conversation: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      person_application = current_user.person_applications.find_by(id: person_application_id)

      unless person_application
        companions = current_user.households.map(&:companions).flatten.compact
        if companions.present?
          person_application = PersonApplication.where(user: companions).find_by(id: person_application_id)
        end
      end

      if person_application.blank?
        return(
          OpenStruct.new(
            conversation: nil,
            errors: [
              error_response(
                'person_application_id',
                'could not be found'
              )
            ]
          )
        )
      end

      if person_application.manual_review? && person_application.documentation_request.blank?
        # Stop the user - we cant generate what docs they need in a comment yet.
        ErrorLog.create(
          location: "#{self.class}#resolve",
          message: 'This Person Application is in manual review but no documentation request exists yet.',
          data: {
            person_application_id: person_application.id
          }
        )
        return(
          OpenStruct.new(
            conversation: nil,
            errors: [
              error_response(
                'person_application_id',
                'does not have a documentation request'
              )
            ]
          )
        )
      end

      creator = Kyc::ManualReview::ConversationCreator.new(
        person_application:
      )
      creator.process

      if creator.conversation.persisted?
        OpenStruct.new(
          conversation: creator.conversation,
          errors: nil
        )
      else
        OpenStruct.new(
          conversation: nil,
          errors: service_errors(creator.errors)
        )
      end
    end
  end
end
