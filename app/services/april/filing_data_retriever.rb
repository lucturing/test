module April
  class FilingDataRetriever
    attr_reader :tax_filing

    def initialize(tax_filing:)
      @tax_filing = tax_filing
    end

    def filing_data
      return @filing_data if @filing_data
      return nil unless filing_model_id

      response = get_filing_data
      if response.status == 403 || response.status == 443
        Rails.cache.delete("april-jwt-#{tax_filing.user.email}")
        response = get_filing_data
      end

      @filing_data = response.status == 200 ? response.data.responseJson : nil
    end

    def get_filing_data
      Vault::Client.new.april_data_model_api.post(
        email: tax_filing.user.email,
        data_model_id: tax_filing.april_model_id
      )
    end

    def filing_model_id
      return @filing_model_id if @filing_model_id

      return tax_filing.april_model_id if tax_filing.april_model_id

      data_model_id = ''

      response =
        Vault::Client.new.april_partner_adapter.post(
          resource: '/v2/outgoing/list'
        )
      return nil unless response.data && response.data.apis
      response
        .data
        .apis
        .each do |data_model|
          if data_model['name'] == 'FILING_DATA_OUT'
            data_model_id = data_model['dataModelId']
          end
        end

      tax_filing.update(april_model_id: data_model_id) if data_model_id
      @filing_model_id = data_model_id
    end
  end
end
