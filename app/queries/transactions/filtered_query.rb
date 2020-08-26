module Transactions
  class FilteredQuery
    attr_reader :user, :transactions, :from, :to, :status, :ownership, :search

    STATUSES = %i[posted pending all]

    def initialize(
      user:, from: nil, to: nil, status: nil, ownership: nil, search: nil
    )
      @user = user
      @from = from || 10.years.ago.beginning_of_day
      @to = to || Time.now.utc.end_of_day
      @status = status.present? ? status.to_sym : :all
      @ownership = ownership.present? ? ownership.to_sym : :all
      @search = search

      unless @status.in? STATUSES
        raise Exception.new(
                "Status must be one of #{STATUSES.join(', ')}, not #{status}"
              )
      end
    end

    def transactions
      query =
        if status == :all
          base
        elsif status == :posted
          base.posted
        elsif status == :pending
          base.pending
        end.where(occurred_at: from..to)

      if search.present?
        possible_amount = search.include?('.') || search.include?('$')
        query =
          if possible_amount
            amount = search.gsub('$', '')
            if amount.include?('.')
              amount = amount.gsub('.', '').to_i
            else
              amount = amount.to_i * 100
            end
            query.where(amount_in_cents: [amount, -amount])
          else
            query.where(
              'name ILIKE ? OR description ILIKE ?',
              "%#{search}%",
              "%#{search}%"
            )
          end
      end
      query
    end

    private

    # @todo - find a way to segment personal vs partner transactions
    def base
      @base ||=
        if ownership == :all
          Tran.where(account_id: user.accounts.pluck(:id))
        elsif ownership == :personal
          Tran.where(account_id: user.accounts.pluck(:id))
        elsif ownership == :partner
          return Tran.none unless user.partner
          Tran.where(account_id: user.partner.accounts.pluck(:id))
        else
          Tran.none
        end
    end
  end
end
