module Mutations
  class SubmitAccountApplication < BaseMutation
    description 'Creates an account application for the logged in user'

    argument :submit_now, Boolean, required: false

    field :account_application, Types::AccountApplicationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(submit_now: true)
      unless current_user
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      # @todo remove these when we start collecting in onboarding
      current_user.profile.update(citizenship: 'US')

      account_app =
        Treasury::Apply.new(user: current_user, partner: current_user.partner)
          .submit

      if account_app.persisted?
        AccountApplications::SubmissionJob.perform_later(id: account_app.id)

        # @todo find a new place to deliver this from
        # account created successfully. invite partner to setup shared.
        # current_user.invitations.unclaimed.map(&:handle_delivery)
        unless current_user.completed_onboarding_at
          current_user.update(completed_onboarding_at: Time.now.utc)
        end
        OpenStruct.new(account_application: account_app, errors: [])
      else
        OpenStruct.new(
          account_application: account_app,
          errors: [error_response('response', account_app.response)]
        )
      end
    end
  end
end
