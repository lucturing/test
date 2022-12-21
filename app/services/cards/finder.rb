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
      if filter == 'all'
        cards
      elsif filter == 'active'
        cards.where(status: 'active')
      elsif filter == 'suspended'
        cards.where(status: 'suspended')
      elsif filter == 'unactivated'
        cards.where(status: 'unactivated')
      elsif filter == 'terminated'
        cards.where(status: 'terminated')
      end
    end
  end
end
