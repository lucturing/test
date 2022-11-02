module Transactions
  class FilteredQuery
    attr_reader :user,
                :transactions,
                :from,
                :to,
                :status,
                :ownership,
                :search,
                :context,
                :account,
                :include_archived

    STATUSES = %i[posted pending all]

    def initialize(
      user:,
      from: nil,
      to: nil,
      status: nil,
      ownership: nil,
      search: nil,
      context: nil,
      include_archived: false,
      account: nil
    )
      @user = user
      @account = account
      @from = from || 10.years.ago.beginning_of_day
      @to = to || Time.now.utc.end_of_day
      @status = status.present? ? status.to_sym : :all
      @ownership = ownership.present? ? ownership.to_sym : :all
      @search = search
      @context = context
      @include_archived = include_archived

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
        end.where(display_date: from..to)

      query = query.not_archived unless include_archived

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
          elsif search.include?('#')
            query.where(
              category_id:
                if account.present?
                  account.team.new_or_existing_category(
                    name: Hashtag.from_hashtag(search)
                  )
                else
                  Category
                    .for_user(user)
                    .find_by(name: Hashtag.from_hashtag(search))
                end
            )
          else
            query.where(
              'name ILIKE ? OR description ILIKE ?',
              "%#{search}%",
              "%#{search}%"
            )
          end
      end

      if context == 'checking'
        # Dont include book transactions from ATS to a goal
        # Dont include subaccount disbursements
        non_checking_trans_ids =
          query.where(code: 'book').where.not(goal_id: nil).pluck(:id)
        query =
          query
            .where.not(id: non_checking_trans_ids)
            .where.not(code: 'subaccount_disbursement')
      end
      query
    end

    private

    def base
      return @base if @base
      @base =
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

      @base = base.where(account_id: account.id) if account

      @base
    end
  end
end
