module Mutations
  module Admin
    class CreateBetaEmail < BaseMutation
      argument :email, ID, required: true

      field :beta_email, Types::BetaEmailType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(email:)
        unless current_admin
          return(
            OpenStruct.new(
              beta_email: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        be = BetaEmail.find_by(email: email)
        if be
          return(
            OpenStruct.new(
              beta_email: be,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        be = BetaEmail.create(email: email, creator: current_admin)

        if be.persisted?
          OpenStruct.new(beta_email: be, errors: [])
        else
          OpenStruct.new(beta_email: be, errors: model_errors(be))
        end
      end
    end
  end
end
