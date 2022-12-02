module Mutations
  module Admin
    class OpenIndividualAccount < BaseMutation
      graphql_name 'AdminOpenIndividualAccount'
      description 'Open an individual account for a user'

      argument :id, ID, required: true

      field :account_application, Types::AccountApplicationType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin
          return(
            OpenStruct.new(
              account_application: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        user = User.find_by(id: id)
        unless user
          return(
            OpenStruct.new(
              account_application: nil,
              errors: [error_response('id', 'does not exist')]
            )
          )
        end

        oia = Users::OpenIndividualAccount.new(user: user)
        unless oia.person_application.present?
          return(
            OpenStruct.new(
              account_application: nil,
              errors: [
                error_response(
                  'id',
                  'does not have an existing account application'
                )
              ]
            )
          )
        end

        account_app = oia.process

        AdminLog.create(
          action: 'Mutations::Admin::OpenIndividualAccount',
          params: {
            user_id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )
        if account_app&.persisted?
          OpenStruct.new(account_application: account_app, errors: [])
        else
          OpenStruct.new(
            account_application: account_app,
            errors: model_errors(account_app)
          )
        end
      end
    end
  end
end
