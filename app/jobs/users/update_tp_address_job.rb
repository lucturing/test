module Users
  class UpdateTpAddressJob < ActiveJob::Base
    queue_as :low
    sidekiq_options retry: 5

    def perform(user_id:)
      user = User.find_by(id: user_id)
      return false if user.blank? || user.accounts.fbo.blank?

      vault_client = Vault::Client.new(context: Vault::Client::TP_FBO_KEY)
      person_ids =
        user
          .account_ownerships
          .joins(:account)
          .where(accounts: { bank_client: :fbo })
          .pluck(:tp_owner_id)

      profile = user&.profile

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
        r = vault_client.person_api.update(id: id, params: params)
        if r&.success?
          error_out('email') unless r.data.email == params[:email]
          unless r.data.phone_number&.gsub(/\D+/, '') ==
                   "1#{params[:phone_number]}"
            error_out('phone_number')
          end
          params[:physical_address].map do |k, v|
            unless r.data.physical_address[k.to_s].presence == v
              error_out("physical-#{k}")
            end
          end
          params[:mailing_address].map do |k, v|
            unless r.data.mailing_address[k.to_s].presence == v
              error_out("mailing-#{k}")
            end
          end
        else
          error_out('request')
        end
      end
    end

    def error_out(field)
      raise SafeJobRetryError, "Failed to update TP address for user - #{field}"
    end
  end
end
