module Mutations
  class DeleteCompanion < BaseMutation
    description 'Deletes a companion'

    argument :id, String, required: true

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    attr_reader :id

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      companion = Companion.find_by(id: id, account: current_user.accounts)
      unless companion
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      # return success if companion is already deleted
      return OpenStruct.new(ok: true, errors: []) unless companion.active?

      Companions::Destroyer.new(companion: companion, deleter: current_user)
        .process
    end
  end
end
