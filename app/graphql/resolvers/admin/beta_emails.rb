module Resolvers
  module Admin
    class BetaEmails < BaseResolver
      type [Types::BetaEmailType], null: true

      def resolve
        return ::BetaEmail.none unless current_admin
        ::BetaEmail.all.order(created_at: :desc)
      end
    end
  end
end
