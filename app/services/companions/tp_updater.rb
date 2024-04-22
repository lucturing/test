module Companions
  class TpUpdater
    attr_reader :companion, :errors

    def initialize(companion:)
      @companion = companion
      @errors = []
    end

    def process
      return false unless companion && companion.external_id.present?

      if response.success?
        data = response.data
        unless data.email == params[:email]
          @errors << { email: 'Failed to update' }
        end
        unless data.phone_number&.gsub(/\D+/, '') ==
                 "1#{companion.phone_number}"
          @errors << { phone_number: 'Failed to update' }
        end
        params[:physical_address].map do |k, v|
          unless data.physical_address[k.to_s].presence == v
            @errors << { "#{k}" => 'Failed to update' }
          end
        end
        params[:mailing_address].map do |k, v|
          unless data.physical_address[k.to_s].presence == v
            @errors << { "#{k}" => 'Failed to update' }
          end
        end
      else
        @errors << {
          response: "Received a status of #{response.status} from TP"
        }
      end
    end
  end

  def params
    @params ||=
      {
        email: companion.email,
        phone_number: companion.phone_number,
        physical_address:
          Address::Domestic.new(
            city: companion.city,
            postal_code: companion.zipcode,
            state: companion.state,
            street_line_1: companion.street_address_1,
            street_line_2: companion.street_address_2
          ).to_hash,
        mailing_address:
          Address::Domestic.new(
            city: companion.mailing_city,
            postal_code: companion.mailing_zipcode,
            state: companion.mailing_state,
            street_line_1: companion.mailing_street_address_1,
            street_line_2: companion.mailing_street_address_2
          ).to_hash
      }
  end

  def response
    @response ||=
      Vault::Client.new.person_api.update(
        id: companion.external_id,
        params: params
      )

    def error_out(field)
      raise SafeJobRetryError, "Failed to update TP address for user - #{field}"
    end
  end
end
