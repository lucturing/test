module ExternalAccounts
  class Destroyer
    attr_reader :external_account, :user

    def initialize(external_account:, user:)
      @external_account = external_account
      @user = user
    end

    def process
      if external_account.plaid_access_token.present? && external_account.siblings.empty?
        delete_in_plaid
      end
      external_account.update(deleted_at: Time.now.utc, deleted_by_id: user.id)
      true
    end

    private

    def delete_in_plaid
      ::PlaidApi::Auth
        .new(keyset: external_account.plaid_client)
        .delete(access_token: external_account.plaid_access_token)
      external_account.update(
        plaid_access_token: nil,
        linked: false,
        plaid_public_token: nil
      )
    end
  end
end
