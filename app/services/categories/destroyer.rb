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
        category: category.name
      )
    end

    def process
      trans_to_reset.update_all(category: Tran::DEFAULT_CATEGORY)
      category.destroy
    end
  end
end
