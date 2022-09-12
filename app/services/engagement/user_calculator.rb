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
      return 0 if first_account_opened.blank?
      total_card_spend =
        user.transactions.where(card: user.cards).sum(&:amount_in_cents).abs
      total_card_spend / spend_month_count
    end

    def support_comment_30_day_count
      user
        .authored_comments
        .joins(:conversation)
        .where(conversation: { code: Conversation::SUPPORT_CODE })
        .where(created_at: COMMENT_THRESHOLD_DAYS.days.ago..Time.current)
        .count
    end

    def spend_month_count
      binding.pry
      (spend_range_start...Date.current) / 1.month
    end

    def spend_range_start
      @spend_range_start ||=
        [SPEND_AVG_THRESHOLD_MONTHS.months.ago, first_account_opened].compact
          .max
    end

    def first_account_opened
      @first_account_opened ||= user.accounts.open.minimum(:created_at)
    end
  end
end
