module Companions
  class HostUserUpdater
    attr_reader :companion, :user, :errors

    def initialize(companion:, user:)
      @user = user
      @companion = companion
      @errors = []
    end

    def process(async: true)
      return true if matches?
      companion.update(
        mailing_city: user.profile.mailing_city,
        mailing_state: user.profile.mailing_state,
        mailing_street_address_1: user.profile.mailing_street_address_1,
        mailing_street_address_2: user.profile.mailing_street_address_2,
        mailing_zipcode: user.profile.mailing_zipcode,
        skip_upstream_update: !async
      )

      if !async
        companion.upstream_updater.process
        @errors = companion.upstream_updater.errors
      end
    end

    def matches?
      companion.mailing_city == user.profile.mailing_city &&
        companion.mailing_state == user.profile.mailing_state &&
        companion.mailing_street_address_1 ==
          user.profile.mailing_street_address_1 &&
        companion.mailing_street_address_2 ==
          user.profile.mailing_street_address_2 &&
        companion.mailing_zipcode == user.profile.mailing_zipcode
    end
  end
end
