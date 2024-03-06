module Astra
  module Transfers
    class Sync
      class << self
        def for_user(user:)
          user
            .account_ownerships
            .where.not(astra_id: nil)
            .map do |account_ownership|
              new(user: user, account: account_ownership.account).process
            end
        end
      end

      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :user, :account, :errors

      def initialize(user:, account:)
        @user = user
        @account = account
        @errors = []
      end

      def process
        ensure_authorization

        return false if errors.present?

        unless response.success? && response.data.transfers
          ErrorLog.create(
            location: "#{self.class.name}#process",
            message: 'Fetcing Astra Transfers was unsuccessful',
            data: response.data.to_h.merge(user_id: user.id),
            source: account
          )
          return false
        end

        response
          .data
          .transfers
          .map do |transfer_data|
            Astra::Transfers::Creator.new(data: transfer_data, user: user)
              .process
          end
      end

      def response
        vault_client.astra_transfers_api.all(
          access_token: user.astra_access_token,
          account_id: account.astra_id_for(user: user)
        )
      end
    end
  end
end
