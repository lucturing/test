module Mutations
  class SendManualReviewNotifiers < BaseMutation
    description 'Triggers a re-delivery of the manual review notifiers for an account application'

    argument :id, ID, required: true

    field :ok, Boolean, null: false
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('currentUser', 'must be signed in')]
          )
        )
      end

      account_application = AccountApplication.find_by(id:)

      unless account_application.manual_review?
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'is not in manual review')]
          )
        )
      end

      current_user_is_on_it =
        account_application.users.map(&:id).include?(current_user.id)
      is_for_companion =
        account_application
        .person_applications
        .where(user_type: Companion.name).present?

      unless current_user_is_on_it || is_for_companion
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'could not be found for this user')]
          )
        )
      end

      if account_application.companion?
        Kyc::ManualReview::CompanionNotifier.new(
          account_application:
        ).process(force_resend: true)
      else
        Kyc::ManualReview::Notifier
          .new(account_application:)
          .process(force_resend: true)
      end
      OpenStruct.new(ok: true, errors: [])
    end
  end
end
