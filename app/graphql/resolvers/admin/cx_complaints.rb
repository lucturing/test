module Resolvers
  module Admin
    class CxComplaints < BaseResolver
      argument :search, String, required: false

      type [Types::AdminCxComplaintType], null: true

      def resolve(search: nil, conversation_id: nil)
        return nil unless current_admin

        users = ::User.none
        if search.present?
          search_param = "%#{search}%"
          pfm_user_ids =
            PfmUser
              .where(
                'email ILIKE ? OR first_name ILIKE ? or last_name ILIKE ?',
                search_param,
                search_param,
                search_param
              )
              .pluck(:id)

          user_ids =
            Profile
              .where('legal_first_name ILIKE ?', search_param)
              .pluck(:user_id)

          users =
            ::User
              .where(pfm_user_id: pfm_user_ids)
              .or(::User.where(id: user_ids))

          CxComplaint.where(id: user_ids)
        end
        CxComplaint.all
      end
    end
  end
end
