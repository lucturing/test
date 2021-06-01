module Resolvers
  module Admin
    class LimitRestrictions < BaseResolver
      argument :limited_object_id, ID, required: true
      argument :limited_object_type, String, required: true
      argument :limit_type, String, required: false

      type Types::LimitRestrictionType, null: true

      def resolve(limited_object_id:, limited_object_type:, limit_type: nil)
        return nil unless current_admin

        if limit_type.present?
          limit =
            ::LimitRestriction.where(
              limited_object_id: limited_object_id,
              limited_object_type: limited_object_type,
              limit_type: limit_type
            )
        else
          limit =
            ::LimitRestriction.where(
              limited_object_id: limited_object_id,
              limited_object_type: limited_object_type
            )
        end
      end
    end
  end
end
