module Users
  class Finder
    attr_reader :search_criteria

    def initialize(search_criteria:)
      @search_criteria = search_criteria
    end

    def search
      if search_criteria.include?('acct_')
        # tp account search
        users =
          ::User.joins(:accounts).where(accounts: { tp_id: search_criteria })
      elsif search_criteria.include?('psn_')
        # tp person search
        users =
          ::User
            .joins(:account_ownerships)
            .where(account_ownerships: { tp_owner_id: search_criteria })
      elsif search_criteria.include?('aact_')
        # tp account application search
        users =
          ::User.where(
            id: ::AccountApplication.find_by(tp_id: search_criteria)&.user_ids
          )
      elsif search_criteria == 'closed' || search_criteria == 'open'
        users =
          ::User.joins(:accounts).where(accounts: { status: search_criteria })
      elsif search_criteria !~ /\D/
        users = ::User.where(id: search_criteria)
      else
        search_param = "%#{search_criteria}%"
        pfm_user_ids =
          PfmUser
            .where(
              "email ILIKE ? OR first_name ILIKE ? or last_name ILIKE ? or first_name || ' ' || last_name ILIKE ?",
              search_param,
              search_param,
              search_param,
              search_param
            )
            .pluck(:id)

        user_ids =
          Profile
            .where('legal_first_name ILIKE ?', search_param)
            .pluck(:user_id)
        users =
          ::User.where(pfm_user_id: pfm_user_ids).or(::User.where(id: user_ids))
      end
    end
  end
end
