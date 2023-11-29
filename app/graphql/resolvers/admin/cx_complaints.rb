module Resolvers
  module Admin
    class CxComplaints < BaseResolver
      PER_PAGE = 30
      argument :search, String, required: false
      argument :page, Integer, required: false
      argument :ids, [ID], required: false
      argument :complaint_origin, String, required: false
      argument :filter, Types::Enum::CxComplaintFilterType, required: false

      type Types::AdminCxComplaintPaginationType, null: true

      def resolve(
        search: nil,
        page: 1,
        ids: nil,
        complaint_origin: nil,
        filter: 'all'
      )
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

        if complaint_origin.present?
          complaints = ::CxComplaint.where(complaint_origin: complaint_origin)
        end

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

          user_ids =
            users =
              ::User.where(
                'email ILIKE ? OR first_name ILIKE ? or last_name ILIKE ? OR legal_first_name ILIKE ?',
                search_param,
                search_param,
                search_param,
                search_param
              )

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
