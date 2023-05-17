module Cards
  class Finder
    attr_reader :user_ids, :filter, :account_id

    def initialize(user_ids:, filter:, account_id: nil)
      @user_ids = user_ids
      @filter = filter
      @account_id = account_id
    end

    def find
      cards =
        if account_id.present?
          Card.where(user_id: user_ids, account_id: account_id)
        else
          Card.where(user_id: user_ids)
        end

      filtered_cards = apply_filtering(cards)
    end

    private

    def apply_filtering(cards)
      filter == 'all' ? cards : cards.where(status: filter)
    end
  end
end
