module Types
  module Enum
    class Waitlist < Base
      graphql_name 'Waitlist'
      description 'waitlists the user can join'

      ::Waitlist.names.values.each { |val| value val }
    end
  end
end
