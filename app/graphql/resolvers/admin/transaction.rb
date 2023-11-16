module Resolvers
  module Admin
    class Transaction < BaseResolver
      type Types::AdminTransactionType, null: true

      argument :id, ID, required: true

      def resolve(id:)
        return nil unless current_admin
        ::Tran.find_by(id: id)
      end
    end
  end
end
