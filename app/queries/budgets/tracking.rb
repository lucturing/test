module Budgets
  class Tracking
    attr_reader :user,
                :range_start,
                :range_end,
                :grouping,
                :appended_opts,
                :account

    def initialize(
      user:,
      range_start:,
      range_end:,
      grouping:,
      appended_opts: {},
      account: nil
    )
      unless grouping.to_s.downcase.in?(Category::GROUPINGS)
        raise Exception.new(
                "grouping must be one of #{Category::GROUPINGS.join(',')}"
              )
      end
      @user = user
      @account = account
      @range_start =
        range_start.is_a?(String) ? DateTime.parse(range_start) : range_start
      @range_end =
        range_end.is_a?(String) ? DateTime.parse(range_end) : range_end
      @grouping = grouping.downcase
      @appended_opts = appended_opts
    end

    def data
      base_id = "#{user.id}-#{grouping}-#{range_start.to_i}-#{range_end.to_i}"
      h =
        {
          id: base_id,
          grouping: grouping,
          range_start: range_start.iso8601,
          range_end: range_end.iso8601,
          budget_amount_in_cents: 0,
          budget_set_by_user: false,
          amount_in_cents: base_trans.pluck(:amount_in_cents).sum,
          segments: []
        }.merge(appended_opts)
      categories.map do |category|
        tracking =
          if appended_opts[:frequency]
            category.category_trackings.find_by(
              scope: appended_opts[:frequency]
            )
          else
            nil
          end
        h[:segments] << {
          id: "#{base_id}-#{category.name}",
          category: category,
          amount_in_cents: trans_amount_for(category),
          budget_amount_in_cents: tracking ? tracking.amount_in_cents : 0,
          budget_set_by_user: tracking ? true : false
        }
      end
      OpenStruct.new(h)
    end

    def categories
      @categories ||=
        if account.present?
          (account.team&.categories || Category.none).send(grouping.to_sym)
        else
          # TODO: revert to commented-out code once final migrations have been run
          (user.relationships.active.first&.categories || Category.none).send(
            grouping.to_sym
          )
          # user.teams.active.with_open_accounts.first&.categories ||
          #   Category.none
        end
    end

    def trans_amount_for(category)
      base_trans.map do |t|
        t.category_id == category.id ? t.amount_in_cents : 0
      end.sum
    end

    def base_trans
      @base_trans ||=
        Transactions::FilteredQuery
          .new(user: user, from: range_start, to: range_end, account: account)
          .transactions
          .where(category: categories)
    end
  end
end
