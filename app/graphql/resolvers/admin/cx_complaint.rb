module Resolvers
  module Admin
    class CxComplaint < BaseResolver
      argument :id, ID, required: false

      type Types::AdminCxComplaintType, null: true

      def resolve(id:)
        return nil unless current_admin

        ::CxComplaint.find_by(id: id)
      end
    end
  end
end
