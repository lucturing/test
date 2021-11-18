module Mutations
  module Admin
    class ResubmitAccountApplication < BaseMutation
      description 'Recreates a person application for the queried user, submits person applications for both users before resubmitting account application'

      argument :id, ID, required: true
      argument :field, String, required: false
      argument :value, String, required: false

      field :account_application, Types::AccountApplicationType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, field: nil, value: nil)
        unless current_admin
          return(
            resubmittal_failure(error: 'admin', message: 'must be signed in')
          )
        end

        user = User.find_by(id: id)

        unless user
          return(
            resubmittal_failure(error: 'user', message: 'could not be found')
          )
        end

        original_app = user.account_applications.not_archived.last

        unless original_app
          return(
            resubmittal_failure(
              error: 'previous_account_application',
              message: 'could not be found'
            )
          )
        end

        user_app =
          if field.present? && value.present?
            AccountApplications::RekeyPersonApplication
              .new(user: user)
              .process(field: field, value: value)
          else
            user
              .person_applications
              .where(bank_client: user_app.bank_Client)
              .order(:created_at)
              .last
          end

        partner_app =
          user
            .partner
            .person_applications
            .where(bank_client: user_app.bank_client)
            .order(:created_at)
            .last

        unless partner_app
          return(
            resubmittal_failure(
              error: 'partner_app',
              message: 'could not be found'
            )
          )
        end

        resubmitter =
          AccountApplications::Resubmit.new(
            original_application: original_app,
            new_user_app: user_app,
            new_partner_app: partner_app
          )

        new_app = resubmitter.process

        OpenStruct.new(account_application: new_app, errors: [])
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
