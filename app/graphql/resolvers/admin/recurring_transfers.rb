module Resolvers
  module Admin
    class RecurringTransfers < BaseResolver
      type [Types::RecurringTransferType], null: true

      argument :user_id, ID, required: true

      def resolve(user_id:)
        return nil unless current_admin

        user = User.find_by(id: user_id)
        RecurringTransfer.where(creator_id: [user.id, user.partner&.id].compact)
      end
    end
  end
end
