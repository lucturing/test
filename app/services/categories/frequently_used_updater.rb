module Categories
  class FrequentlyUsedUpdater
    def self.enqueue_all
      Team
        .joins(:accounts)
        .merge(
          Account.where(
            id:
              Tran
                .where(updated_at: 2.days.ago..Time.now.utc)
                .distinct(:account_id)
                .select(:account_id)
          )
        )
        .map { |team| FrequentlyUsedUpdaterJob.perform_later(team_id: team.id) }
    end

    attr_reader :team

    def initialize(team:)
      @team = team
    end

    def process
      return unless primary_account

      team.categories.update_all(frequently_used: false,
                                 updated_at: Time.current)
      update_actual_transaction_categories
      update_most_frequent_categories
    end

    def from
      90.days.ago.beginning_of_day
    end

    def primary_account
      @primary_account ||= team.accounts&.open&.last
    end

    def update_actual_transaction_categories
      Category
        .where(
          id:
            Tran
              .where(
                account_id: primary_account.id,
                display_date: from..Time.now.utc
              )
              .distinct(:category_id)
              .pluck(:category_id)
        )
        .update_all(frequently_used: true,
                    updated_at: Time.current)
    end

    def update_most_frequent_categories
      category_ids =
        Tran
        .where(
          account_id: primary_account.id,
          display_date: from..Time.now.utc
        )
        .select('category_id, count(trans.category_id) as count')
        .group('trans.category_id')
        .order(count: 'desc')
        .limit(6)
        .pluck(:category_id)
      Category.where(id: category_ids).update_all(frequently_used: true,
                                                  updated_at: Time.current)
    end
  end
end
