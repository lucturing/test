module Resolvers
  class TransfersInProcessing < BaseResolver
    type [Types::TransferType], null: true

    def resolve
      return Transfer.none unless current_user

      user_ids = [current_user, current_user.partner&.id].compact
      base = Transfer.where(creator_id: user_ids)

      base.where(status: %w[processing sent]).select { |t| t.trans.empty? }
    end
  end
end
