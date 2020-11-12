module Categories
  class Destroyer
    attr_reader :category

    def initialize(category:)
      @category = category
    end

    def primary_relationship_user_account_ids
      @primary_relationship_user_account_ids ||=
        category.relationship.primary_user.accounts.map(&:id)
    end

    def trans_to_reset
      Tran.where(
        account_id: primary_relationship_user_account_ids,
        category_id: category.id
      )
    end

    def process
      trans_to_reset.distinct(:account_id).map do |t|
        other_expense =
          t.account.users.first.categories.find_by(name: Tran::DEFAULT_CATEGORY)
        Tran.where(account_id: t.account_id, category_id: category.id)
          .update_all(category_id: other_expense&.id)
      end
      category.destroy
    end
  end
end
