module Types
  module Enum
    class Waitlist < Base
      graphql_name 'Waitlist'
      description 'waitlists the user can join'

      value 'bills'
      value 'savings_goals'
      value 'mail_a_check'
    end
  end
end