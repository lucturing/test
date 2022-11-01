module Resolvers
  module Admin
    class CxComplaints < BaseResolver
      PER_PAGE = 30
      argument :search, String, required: false
      argument :page, Integer, required: false
      argument :ids, [ID], required: false
      argument :filter, Types::Enum::CxComplaintFilterType, required: false

      type Types::AdminCxComplaintPaginationType, null: true

      def resolve(search: nil, page: 1, ids: nil, filter: 'all')
        unless current_admin
          return OpenStruct.new(complaints: ::CxComplaint.none, page_count: 1)
        end

        if ids.present?
          users = ::User.where(id: ids)

          unless users.present?
            return OpenStruct.new(complaints: ::CxComplaint.none, page_count: 1)
          end

          complaints = ::CxComplaint.where(requester_id: users.map { |u| u.id })

          return(
            OpenStruct.new(
              complaints:
                complaints
                  .order(updated_at: :desc)
                  .paginate(page: page, per_page: PER_PAGE),
              page_count: (complaints.count.to_f / PER_PAGE).ceil
            )
          )
        end

        complaints = ::CxComplaint.all

        complaints =
          if filter == 'resolved'
            complaints.resolved
          elsif filter == 'unresolved'
            complaints.unresolved
          else
            complaints
          end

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

          unless pfm_user_ids.count > 0
            return OpenStruct.new(complaints: ::CxComplaint.none, page_count: 1)
          end

          user_ids =
            Profile
              .where('legal_first_name ILIKE ?', search_param)
              .pluck(:user_id)

          users =
            ::User
              .where(pfm_user_id: pfm_user_ids)
              .or(::User.where(id: user_ids))

          unless users.present?
            return OpenStruct.new(complaints: ::CxComplaint.none, page_count: 1)
          end

          complaints = complaints.where(requester_id: users.map { |u| u.id })
        end

        OpenStruct.new(
          complaints:
            complaints
              .order(updated_at: :desc)
              .paginate(page: page, per_page: PER_PAGE),
          page_count: (complaints.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end
