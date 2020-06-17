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

      unless current_user.partner
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('user', 'must have a partner')]
          )
        )
      end

      account_app =
        AccountApplication.create(
          user_ids: [current_user.id, current_user.partner.id],
          product: 'joint_checking'
        )

      unless account_app.valid_for_submission?
        return(
          OpenStruct.new(
            account_application: account_app,
            errors:
              account_app.missing_submission_keys.map do |k|
                error_response(k, 'must be present')
              end
          )
        )
      end

      if submit_now
        account_app.submit

        if account_app.success?
          # account created successfully. invite partner to setup shared.
          current_user.invitations.unclaimed.map(&:handle_delivery)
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
      else
        AccountApplications::SubmissionJob.perform_later(id: account_app.id)
        OpenStruct.new(
          account_application: account_app, errors: model_errors(account_app)
        )
      end
    end
  end
end
