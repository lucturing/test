module Resolvers
  module Admin
    class InternalAdjustments < BaseResolver
      PER_PAGE = 50
      argument :account_id, ID, required: false
      argument :page, Integer, required: false
      argument :start_date, String, required: false
      argument :end_date, String, required: false

      type Types::AdminInternalAdjustmentsPaginationType, null: true

      def resolve(account_id: nil, page: 1, start_date: nil, end_date: nil)
        unless current_admin
          return(
            OpenStruct.new(
              internal_adjustments: ::InternalAdjustment.none,
              page_count: 1
            )
          )
        end

        AdminLog.create(
          action: 'Resolvers::Admin::InternalAdjustments',
          params: {
            account_id: account_id,
            page: page
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        account = ::Account.find_by(id: account_id) if account_id

        ias =
          if account
            ::InternalAdjustment
              .where(from: account)
              .or(::InternalAdjustment.where(to: account))
          else
            ::InternalAdjustment.all
          end

        if start_date.present? && end_date.present?
          ias =
            ias.where(
              created_at:
                Date.parse(start_date).beginning_of_day..Date.parse(end_date)
                  .end_of_day
            )
        end

        total = ias.count

        OpenStruct.new(
          internal_adjustments:
            ias
              .order(created_at: :desc)
              .paginate(page: page, per_page: PER_PAGE),
          page_count: (total.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end
