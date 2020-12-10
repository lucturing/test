module Resolvers
  class CheckDeposit < BaseResolver
    argument :id, ID, required: true

    type Types::CheckDepositType, null: true

    def resolve(id:)
      return nil unless current_user

      ::CheckDeposit.find_by(
        id: id, creator_id: [current_user.id, current_user&.partner&.id].compact
      )
    end
  end
end
