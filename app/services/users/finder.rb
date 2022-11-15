module Users
  class Finder
    attr_reader :search_criteria

    def initialize(search_criteria:)
      @search_criteria = search_criteria
    end

    def strip_criteria(type)
      search_criteria.gsub("#{type}: ", '').gsub("#{type}:", '')
    end

    def search
      if search_criteria.include?('acct_')
        # account search
        users =
          ::User.where(id: ::Account.find_by(tp_id: search_criteria)&.user_ids)
      elsif search_criteria.include?('psn_')
        # person search
        users =
          ::User.where(
            id: AccountOwnership.find_by(tp_owner_id: search_criteria)&.user_id
          )
      elsif search_criteria.include?('aact_')
        # account application search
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
              'email ILIKE ? OR first_name ILIKE ? or last_name ILIKE ? or first_name || \' \' || last_name ILIKE ?',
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
