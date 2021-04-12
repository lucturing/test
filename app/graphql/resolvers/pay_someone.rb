module Resolvers
  class PaySomeone < BaseResolver
    type [Types::Union::PaySomeoneType], null: true

    argument :filter,
             String,
             required: false,
             description: 'The filtering of upcoming vs historical'

    def resolve(filter: 'upcoming')
      return nil unless current_user

      ::PaySomeone::Query.new(user: current_user, filter: filter).results
    end
  end
end
