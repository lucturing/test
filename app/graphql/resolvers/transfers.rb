module Resolvers
  class Transfers < BaseResolver
    type [Types::TransferType], null: true

    def resolve
      return Transfer.none unless current_user
      Transfer.where(
        creator_id: [current_user, current_user.partner&.id].compact
      )
    end
  end
end
