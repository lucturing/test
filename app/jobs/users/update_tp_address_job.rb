module Users
  class UpdateTpAddressJob < ActiveJob::Base
    queue_as :low
    sidekiq_options retry: 5

    def perform(user_id:)
      user = User.find_by(id: user_id)
      profile = user&.profile
      raise SafeJobRetryError, 'User could not be found' if user.blank?

      return false if user.accounts.fbo.blank?

      vault_client = Vault::Client.new(context: Vault::Client::TP_FBO_KEY)
      person_ids =
        user
          .account_ownerships
          .joins(:account)
          .where(accounts: { bank_client: :fbo })
          .pluck(:tp_owner_id)
      params = {
        email: user.email,
        phone_number: user.phone_number,
        physical_address:
          Address::Domestic.new(
            city: profile.city,
            postal_code: profile.zipcode,
            state: profile.state,
            street_line_1: profile.street_address_1,
            street_line_2: profile.street_address_2
          ).to_hash,
        mailing_address:
          Address::Domestic.new(
            city: profile.mailing_city,
            postal_code: profile.mailing_zipcode,
            state: profile.mailing_state,
            street_line_1: profile.mailing_street_address_1,
            street_line_2: profile.mailing_street_address_2
          ).to_hash
      }

      person_ids.each do |id|
        vault_client.person_api.update(id: id, params: params)
      end
    end
  end
end
