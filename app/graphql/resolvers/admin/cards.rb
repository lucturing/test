module Resolvers
  module Admin
    class Cards < BaseResolver
      type [Types::AdminCardType], null: true

      argument :user_ids, [ID], required: true
      argument :account_id, ID, required: false
      argument :filter, Types::Enum::CardFilterType, required: false

      def resolve(user_ids:, filter: 'all', account_id: nil)
        return ::Card.none unless current_admin

        ::Cards::Finder.new(
          user_ids: user_ids,
          filter: filter,
          account_id: account_id
        ).find
      end
    end
  end
end
