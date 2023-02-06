module Resolvers
  module Admin
    class InfoChangeRequest < BaseResolver
      argument :id, ID, required: true
      type Types::AdminInfoChangeRequestType, null: true

      def resolve(id: nil)
        return nil unless current_admin

        ::InfoChangeRequest.find_by(id: id)
      end
    end
  end
end
