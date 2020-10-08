module Resolvers
  class Quotes < BaseResolver
    argument :all, Boolean, required: false

    type [Types::QuoteType], null: true

    def resolve(all: false)
      return ::Quote.none unless current_user
      all ? ::Quote.all : [::Quote.offset(rand(Quote.count)).first]
    end
  end
end
