module Resolvers
  module Admin
    class Cards < BaseResolver
      type [Types::CardType], null: true

      argument :user_id, ID, required: true
      argument :account_id, ID, required: false
      argument :filter, String, required: false

      def resolve(user_id:, filter: 'all', account_id: nil)
        return nil unless current_admin

        finder =
          ::Cards::Finder.new(
            user_id: user_id,
            filter: filter,
            account_id: account_id
          ).find
      end
    end
  end
end
