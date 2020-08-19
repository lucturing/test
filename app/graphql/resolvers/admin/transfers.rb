module Resolvers
  module Admin
    class Transfers < BaseResolver
      type [Types::TransferType], null: true

      argument :creator_id, ID, required: true

      def resolve(creator_id:)
        return Transfer.none unless current_admin

        creator = User.find_by(id: creator_id)
        transfers = Transfer.where(creator_id: creator_id)
      end
    end
  end
end
