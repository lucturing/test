module Users
  class AccountClosedHandler
    attr_reader :user

    def initialize(user:)
      @user = user.reload # ensure we have the freshest of data
    end

    def process
      return if user.accounts.open.any?

      SystemLog.create(
        creator: user,
        context: 'info',
        event: 'all_accounts_closed',
        message: 'All open accounts for this user have closed',
        data: {
          person_application_ids_invalidated:
            user.person_applications.valid.map(&:id)
        }
      )
      user.person_applications.valid.map(&:invalidate)
    end
  end
end
