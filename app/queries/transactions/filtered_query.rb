module Transactions
  class FilteredQuery
    attr_reader :user, :transactions, :from, :to, :status

    STATUSES = [:posted, :pending, :all]

    def initialize(user:, from: nil, to: nil, status: nil)
      @user = user
      @from = from || 10.years.ago.beginning_of_day
      @to = to || Time.now.utc.end_of_day
      @status = status.present? ? status.to_sym : :all

      unless @status.in? STATUSES
        raise Exception.new("Status must be one of #{STATUSES.join(', ')}, not #{status}")
      end
    end

    def transactions
      if status == :all
        base.where('authorized_at >= ? AND authorized_at <= ?', from, to).or(
          base.where('posted_at >= ? AND posted_at <= ?', from, to)
        )
      elsif status == :posted
        base.posted.where(posted_at: from..to)
      elsif status == :pending
        base.pending.where(authorized_at: from..to)
      end
    end

    private

    def base
      @base ||= Tran.where(
        account_id: Accounts::FilteredQuery.new(user: user).accounts.pluck(:id)
      )
    end
  end
end