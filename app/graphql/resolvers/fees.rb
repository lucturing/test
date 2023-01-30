module Resolvers
  class Fees < BaseResolver
    type [Types::FeeType], null: true

    def resolve
      return [] unless current_user
      Fee::FEES.map do |name, amt|
        OpenStruct.new(id: name, amount_in_cents: amt)
      end
    end
  end
end
