module Resolvers
  module Admin
    class Goal < BaseResolver
      argument :id, ID, required: true
      type Types::AdminGoalType, null: true

      def resolve(id:)
        return nil unless current_admin

        ::Goal.find_by(id: id)
      end
    end
  end
end
