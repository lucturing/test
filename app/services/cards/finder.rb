module Cards
  class Finder
    attr_reader :user_id, :filter, :account_id

    def initialize(user_id:, filter:, account_id: nil)
      @user_id = user_id
      @filter = filter
      @account_id = account_id
    end

    def find
      cards =
        if account_id.present?
          Card.where(user_id: user_id, account_id: account_id)
        else
          Card.where(user_id: user_id)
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
