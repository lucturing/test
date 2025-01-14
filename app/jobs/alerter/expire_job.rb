module Alerter
  class ExpireJob < ActiveJob::Base
    queue_as :low

    def perform
      Alert.to_expire.update_all(expired_at: Time.now.utc,
                                 updated_at: Time.current)
    end
  end
end
