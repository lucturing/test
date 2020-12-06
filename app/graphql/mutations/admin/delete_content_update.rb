module Mutations
  module Admin
    class DeleteContentUpdate < BaseMutation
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
        update = ContentUpdate.find_by(id: id)
        unless update
          return(
            OpenStruct.new(
              ok: false, errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if update.destroy
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(ok: false, errors: model_errors(update))
        end
      end
    end
  end
end
