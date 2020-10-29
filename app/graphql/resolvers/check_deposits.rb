module Resolvers
  class CheckDeposits < BaseResolver
    argument :id, ID, required: false

    type [Types::CheckDepositType], null: true

    def resolve
      return CheckDeposit.none unless current_user

      CheckDeposit.where(
        creator_id: [current_user.id, current_user&.partner&.id].compact
      )
    end
  end
end
