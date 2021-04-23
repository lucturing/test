module Resolvers
  module Admin
    class Transfer < BaseResolver
      type Types::TransferType, null: true

      argument :id, ID, required: true

      def resolve(id:)
        return ::Transfer.none unless current_admin
        ::Transfer.find_by(id: id)
      end
    end
  end
end
