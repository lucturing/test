module Bills
  class FindByAccountIds
    attr_reader :user, :account_ids, :reserve_modes
    def initialize(
      user:,
      account_ids: [],
      reserve_modes: [::Bill.reserve_modes[:smart]]
    )
      @user = user
      @account_ids = account_ids
      @reserve_modes = reserve_modes
    end

    # Must return an activerecord query that can be paginated/further refined
    def results
      ::Bill.where(
        account_id: accessible_account_ids,
        reserve_mode: reserve_modes
      ).not_deleted
    end

    private

    def accessible_account_ids
      @accessible_account_ids ||=
        user.accounts.where(id: account_ids).pluck(:id)
    end
  end
end
