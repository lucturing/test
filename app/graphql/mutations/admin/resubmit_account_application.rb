module Mutations
  module Admin
    class ResubmitAccountApplication < BaseMutation
      description 'Recreates a person application for the queried user, submits person applications for both users before resubmitting account application'

      argument :id, ID, required: true

      field :account_application, Types::AccountApplicationType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, field: nil, value: nil)
        unless current_admin
          return(
            resubmittal_failure(error: 'admin', message: 'must be signed in')
          )
        end

        aa = AccountApplication.find_by(id: id)

        unless aa
          return(
            resubmittal_failure(
              error: 'previous_account_application',
              message: 'could not be found'
            )
          )
        end

        new_user_app =
          aa.users.first.person_applications.create(bank_client: aa.bank_client)
        PersonApplications::Submitter.new(person_application: new_user_app)
          .process

        unless new_user_app
          return(
            resubmittal_failure_(
              error: 'new_user_app',
              message: 'could not be created'
            )
          )
        end

        new_partner_app =
          aa.users.last.person_applications.create(bank_client: aa.bank_client)
        PersonApplications::Submitter.new(person_application: new_user_app)
          .process

        unless new_partner_app
          return(
            resubmittal_failure_(
              error: 'new_partner_app',
              message: 'could not be created'
            )
          )
        end

        aa.archive(by: current_admin)

        app_submitter =
          AccountApplications::Submitter.new(
            user_application: new_user_app,
            partner_application: new_partner_app
          )

        app_submitter.process

        OpenStruct.new(
          account_application: app_submitter.account_application,
          errors: []
        )
      end

      def resubmittal_failure(error:, message:)
        OpenStruct.new(
          account_application: nil,
          errors: [error_response(error, message)]
        )
      end
    end
  end
end
