module Users
  class Onboarding
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      user.create_profile unless user.profile

      Alert.create(
        user: user,
        title: 'Fund your account',
        event: 'onboarding_fund_account'
      )
    end
  end
end