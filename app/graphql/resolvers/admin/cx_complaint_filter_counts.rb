module Resolvers
  module Admin
    class CxComplaintFilterCounts < BaseResolver
      type [Types::CxComplaintFilterCountType], null: true

      def resolve
        return nil unless current_admin

        all_complaints = ::CxComplaint.all

        [
          { title: 'all', count: all_complaints.count },
          { title: 'resolved', count: all_complaints.resolved.count },
          { title: 'unresolved', count: all_complaints.unresolved.count }
        ]
      end
    end
  end
end
