module Resolvers
  module Admin
    class Wires < BaseResolver
      PER_PAGE = 25
      argument :page, Integer, required: false
      argument :filter, String, required: false

      type Types::AdminTransfersPaginationType, null: true

      def resolve(filter: nil, page: 1)
        unless current_admin
          return OpenStruct.new(transfers: ::Transfer.none, page_count: 1)
        end

        statuses =
          if filter == 'sent'
            ['sent']
          elsif filter == 'canceled'
            ::Transfer::FAILED_STATUSES
          elsif filter == 'pending'
            ['pending', 'processing', 'hold', nil]
          end

        wires =
          if statuses.present?
            ::Transfer.where(provider: 'wire', status: statuses)
          else
            ::Transfer.where(provider: 'wire')
          end

        OpenStruct.new(
          transfers:
            wires
              .order(created_at: :desc)
              .paginate(page: page, per_page: PER_PAGE),
          page_count: (wires.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end
