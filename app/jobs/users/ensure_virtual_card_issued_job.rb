module Users
  class EnsureVirtualCardIssuedJob < ActiveJob::Base
    queue_as :urgent

    def perform(account_id:, user_id:)
      account = Account.find_by(id: account_id)
      user = account.users.find_by(id: user_id)

      unless account.present? && user.present?
        raise StandardError, "Cannot issue virtual card for account_id ##{
                  account_id
                } and user_id ##{user_id}"
      end

      if user.owner_id_for_account(account).blank?
        raise SafeJobRetryError,
              "Owner ID not yet set for account ##{account_id} and user ##{user_id}"
      end

      return true if user.cards.active.virtual.where(account:).exists?

      Cards::VirtualIssuer.new(user:, account:).process
    end
  end
end
