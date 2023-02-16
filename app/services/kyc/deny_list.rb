module Kyc
  class DenyList
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      return if user.kyc_application_denied_at?

      if denied.exists?
        user.update(
          kyc_application_denied_at: denied.minimum(:external_created_at)
        )
      end
    end

    private

    def denied
      @denied ||= user.kyc_data.denied
    end
  end
end
