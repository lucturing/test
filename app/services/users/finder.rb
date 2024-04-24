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
      elsif search_criteria.include?('phone ')
        users = ::User.where(phone_number: search_criteria.gsub('phone ', ''))
      elsif search_criteria.include?('household ')
        users =
          Household.find_by(id: search_criteria.gsub('household ', ''))
            &.members || User.none
      elsif search_criteria == 'closed' || search_criteria == 'open'
        users =
          ::User.joins(:accounts).where(accounts: { status: search_criteria })
      elsif search_criteria !~ /\D/
        users = ::User.where(id: search_criteria)
      elsif search_criteria.include?('account ')
        account = Account.find_by(id: search_criteria.split(' ').last)
        users = account&.users || User.none
      elsif search_criteria.include?('account_num ')
        num = search_criteria.split(' ').last
        account =
          Account
            .where(mask: num.last(4))
            .select { |a| a.account_number.to_s == num }
            .first
        users = account&.users || User.none
      else
        search_param = "%#{search_criteria}%"
        users =
          User.where(
            "email ILIKE ? OR first_name ILIKE ? OR legal_first_name ILIKE ? OR last_name ILIKE ? OR first_name || ' ' || last_name ILIKE ?",
            search_param,
            search_param,
            search_param,
            search_param,
            search_param
          )
      end
    end
  end
end
