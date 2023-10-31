module Transactions
  class FilteredQuery
    attr_reader :user,
                :transactions,
                :from,
                :to,
                :status,
                :ownership,
                :owner_id,
                :search,
                :context,
                :account,
                :card_id,
                :category_id,
                :via_method,
                :min_amount_in_cents,
                :max_amount_in_cents,
                :include_archived

    STATUSES = %i[posted pending all]

    def initialize(
      user:,
      from: nil,
      to: nil,
      status: nil,
      ownership: nil,
      owner_id: nil,
      search: nil,
      context: nil,
      include_archived: false,
      account: nil,
      card_id: nil,
      category_id: nil,
      via_method: nil,
      min_amount_in_cents: nil,
      max_amount_in_cents: nil
    )
      @user = user
      @account = account
      @from = from || 10.years.ago.beginning_of_day
      @to = to || Time.now.utc.end_of_day
      @status = status.present? ? status.to_sym : :all
      @ownership = ownership.present? ? ownership.to_sym : :all
      @owner_id = owner_id
      @search = search
      @context = context
      @include_archived = include_archived
      @card_id = card_id
      @category_id = category_id
      @via_method = via_method
      @min_amount_in_cents = min_amount_in_cents
      @max_amount_in_cents = max_amount_in_cents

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

      if min_amount_in_cents.present? && max_amount_in_cents.present?
        query =
          query.where(amount_in_cents: min_amount_in_cents..max_amount_in_cents)
      elsif min_amount_in_cents.present?
        query = query.where('amount_in_cents >= ?', min_amount_in_cents)
      elsif max_amount_in_cents.present?
        query = query.where('amount_in_cents <= ?', max_amount_in_cents)
      end

      query =
        case via_method
        when 'ach'
          query
            .joins(:transfer)
            .where(transfers: { provider: Transfer::ACH_KEY })
            .where.not(
              transfers: {
                context: PaySomeone::Query::ZETA_PAY_CONTEXT
              }
            )
        when 'card'
          query.where.not(card_id: nil)
        when 'wire'
          query
            .joins(:transfer)
            .where(transfers: { provider: Transfer::WIRE_KEY })
        when 'check'
          query
            .joins(:transfer)
            .where(transfers: { provider: Transfer::CHECK_ISSUE_KEY })
        when 'mobile_check_deposit'
          query.where.not(check_deposit_id: nil)
        when 'zeta_pay'
          query
            .joins(:transfer)
            .where(transfers: { context: PaySomeone::Query::ZETA_PAY_CONTEXT })
        else
          query
        end
      query = query.where(owner_id: owner_id) if owner_id.present?
      query = query.not_archived unless include_archived
      query = query.where(card_id: card_id) if card_id.present?
      query = query.where(category_id: category_id) if category_id.present?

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
              category:
                Category
                  .for_user(user)
                  .where(name: Hashtag.from_hashtag(search))
            )
          else
            query
              .left_joins(:card)
              .where(
                'trans.name ILIKE ? OR trans.description ILIKE ?',
                "%#{search}%",
                "%#{search}%"
              )
              .or(
                query
                  .left_joins(:card)
                  .where('cards.name ILIKE ?', "%#{search}%")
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
          # I dont think this case is used any more. @annarankin can you think of any?
          # elsif ownership == :partner
          #   return Tran.none unless user.onboarding_partner
          #   Tran.where(account_id: user.onboarding_partner.accounts.pluck(:id))
        else
          Tran.none
        end

      @base = base.where(account_id: account.id) if account

      @base
    end
  end
end
