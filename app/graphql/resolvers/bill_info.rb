module Resolvers
  class BillInfo < BaseResolver
    type Types::BillInfoType, null: true

    def resolve
      return nil unless current_user
      current_user.relationships.active.last&.bill_info
    end
  end
end
