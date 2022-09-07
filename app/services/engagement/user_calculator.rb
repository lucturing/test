module Engagement
  class UserCalculator
    attr_reader :user
    SPEND_AVG_THRESHOLD_MONTHS = 6
    COMMENT_THRESHOLD_DAYS = 30

    def initialize(user:)
      @user = user
    end

    def calculate; end

    def monthly_avg_card_spend
      binding.pry
      user.transactions.from_card.sum(&:amount_in_cents).abs
    end

    def support_comment_30_day_count
      user
        .authored_comments
        .joins(:conversation)
        .where(conversation: { code: Conversation::SUPPORT_CODE })
        .where(created_at: COMMENT_THRESHOLD_DAYS.days.ago..Time.current)
        .count
    end
  end
end
