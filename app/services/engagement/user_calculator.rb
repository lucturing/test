module Engagement
  class UserCalculator
    attr_reader :user
    SPEND_AVG_THRESHOLD_MONTHS = 6
    COMMENT_THRESHOLD_DAYS = 30
    DD_THRESHOLD_DAYS = 30

    def initialize(user:)
      @user = user
    end

    def calculate; end

    def first_vip_interest_paid_at
      ::InternalAdjustment
        .where(
          code: InternalAdjustment::INTEREST_DISBURSEMENT_CODE,
          subcode: 'vip',
          to: user.accounts
        )
        .minimum(:processing_completed_at)
      # first_dd_snapshot =
      #   MonthlyAccountSnapshot
      #     .where(
      #       account: user.accounts,
      #       interest_rate: ::Account::DD_TIER_INTEREST_RATE
      #     )
      #     .order(year: :asc, month: :asc)
      #     .first
      # return unless first_dd_snapshot.present?

      # snapshot_date =
      #   Date.parse("01-#{first_dd_snapshot.month}-#{first_dd_snapshot.year}")
      # month_range =
      #   (snapshot_date.end_of_month..snapshot_date.next_month.end_of_month)
      # user
      #   .transactions
      #   .where(interest: true, occurred_at: month_range)
      #   .minimum(:created_at)
    end

    def bill_reserve_balance
      user.accounts.map { |a| a.balances.bill_reserve_balance }.sum
    end

    def monthly_subaccount_tx_volume
      spent_from_txes.count
    end

    def sent_wire_count
      successful_wire_xfers.count
    end

    def dd_tx_30_day_count
      dd_txes.count
    end

    def monthly_avg_card_volume
      return 0 if first_account_opened.blank?

      (card_txes.count.to_f / spend_month_count).round(2)
    end

    def monthly_avg_card_spend
      return 0 if first_account_opened.blank?

      card_txes.sum(&:amount_in_cents).abs / spend_month_count
    end

    def support_comment_30_day_count
      user
        .authored_comments
        .joins(:conversation)
        .where(conversation: { code: Conversation::SUPPORT_CODE })
        .where(created_at: COMMENT_THRESHOLD_DAYS.days.ago..Time.current)
        .count
    end

    private

    def engagement_record
      @engagement_record ||= ::EngagementProfile.find_or_create_by(source: user)
    end

    def successful_wire_xfers
      ::Transfer
        .paysomeone
        .wire
        .where(creator: user)
        .where.not(transaction_appeared_at: nil)
    end

    def dd_txes
      @dd_txes ||=
        user.transactions.direct_deposit.where(
          bank_timestamp: (DD_THRESHOLD_DAYS.days.ago..Date.current)
        )
    end

    def spent_from_txes
      @spent_from_txes ||=
        begin
          in_range = user.transactions.where(occurred_at: spend_range)

          in_range
            .where.not(subaccount_id: nil)
            .or(in_range.where.not(bill_payment_id: nil))
        end
    end

    def card_txes
      @card_txes ||=
        user.transactions.where(card: user.cards, bank_timestamp: spend_range)
    end

    def spend_month_count
      # Will be a max of 6; less for new accounts. Using `min` here because
      # if we're partway through a month, we might get 7 distinct months from
      # that group_by(&:month) call.
      @spend_month_count ||=
        [
          spend_range.group_by(&:month).keys.count,
          SPEND_AVG_THRESHOLD_MONTHS
        ].min
    end

    def spend_range
      @spend_range ||= (spend_range_start..Date.current)
    end

    def spend_range_start
      # Account opened date or max six months ago.
      @spend_range_start ||=
        first_account_opened.clamp(
          SPEND_AVG_THRESHOLD_MONTHS.months.ago,
          Date.current
        ).to_date
    end

    def first_account_opened
      @first_account_opened ||= user.accounts.open.minimum(:created_at)
    end
  end
end
