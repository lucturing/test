module Users
  class IvrKeyExpiryJob < ActiveJob::Base
    queue_as :low

    def perform
      User.where('rotate_ivr_keys_at <= ?', Time.now.utc).update_all(
        ivr_key_1: nil, ivr_key_2: nil
      )
    end
  end
end
