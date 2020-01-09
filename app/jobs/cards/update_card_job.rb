module Cards
  class UpdateCardJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      id ? update(account_id: account_id) : update_all
    end

    def update(account_id:)
      account = Account.find_by(id: account_id)
      Galileo::Cards.new(account: account).update_cards if account
    end

    def update_all
      Account.select(:id).map do |account|
        UpdateCardJob.perform_later(account_id: account.id)
      end
    end
  end
end
