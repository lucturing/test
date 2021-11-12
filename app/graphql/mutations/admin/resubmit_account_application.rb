module Mutations
  module Admin
    class ResubmitAccountApplication < BaseMutation
      description 'Resubmits person applications for both users before resubmitting an account application'

      argument :id, ID, required: true
      argument :field, String, required: true
      argument :value, String, required: true

      field :account_application, Types::AccountApplicationType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, field:, value:)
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
              errors: [error_response('user', 'could not be found')]
            )
          )
        end

        original_app = user.account_applications.last
        user_app =
          AccountApplications::RekeyPersonApplication
            .new(user: user)
            .process(field: field, value: value)
        partner_app =
          user
            .partner
            .person_applications
            .where(bank_client: user_app.bank_client)
            .order(:created_at)
            .last

        resubmitter =
          AccountApplications::Resubmit.new(
            original_application: original_app,
            new_user_app: user_app,
            new_partner_app: partner_app
          )
        if (resubmitter.process)
          OpenStruct.new(
            account_application: resubmitter.account_application,
            errors: []
          )
        else
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('user', 'could not be found')]
          )
        end
      end
    end
  end
end
