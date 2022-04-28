module Resolvers
  module Admin
    class Payments < BaseResolver
      PER_PAGE = 30
      argument :account_id, ID, required: true
      argument :provider, Types::Enum::PaymentProviderType, required: false
      argument :page, Integer, required: false

      type Types::AdminTransfersPaginationType, null: true

      def resolve(account_id:, provider: 'all', page: 1)
        unless current_admin
          return OpenStruct.new(transfers: ::Transfer.none, page_count: 1)
        end

        account = ::Account.find_by(id: account_id)

        unless account
          return OpenStruct.new(transfers: ::Transfer.none, page_count: 1)
        end

        payments =
          ::Transfer.where(account: account).where(context: 'paysomeone')

        payments = payments.where(provider: provider) if provider != 'all'

        OpenStruct.new(
          transfers:
            payments
              .order(process_on: :desc)
              .paginate(page: page, per_page: PER_PAGE),
          page_count: (payments.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end
