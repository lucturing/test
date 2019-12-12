module Resolvers
  class Ping < BaseResolver
    type Boolean, null: true

    def resolve
      true
    end
  end
end