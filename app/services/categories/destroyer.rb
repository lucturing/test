module Categories
  class Destroyer
    attr_reader :category

    def initialize(category:)
      @category = category
    end

    def account_ids
      # TODO: revert to commented-out code once final migrations have been run
      @account_ids ||= category.relationship.primary_user.accounts.map(&:id)
      # @account_ids ||= category.team&.account_ids
    end

    def trans_to_reset
      Tran.where(account_id: account_ids, category_id: category.id)
    end

    def process
      trans_to_reset
        .distinct(:account_id)
        .map do |t|
          other_expense = t.account.team.default_category
          Tran
            .where(account_id: t.account_id, category_id: category.id)
            .update_all(category_id: other_expense&.id)
        end
      category.destroy
    end
  end
end
