module Mutations
  module Admin
    class DeleteBetaEmail < BaseMutation
      argument :id, ID, required: true

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false, errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        be = ::BetaEmail.find_by(id: id)
        unless be
          return(
            OpenStruct.new(
              ok: false, errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if be.destroy
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(ok: false, errors: model_errors(be))
        end
      end
    end
  end
end
