module April
  class FilingDataRetriever
    attr_reader :tax_filing

    def initialize(tax_filing:)
      @tax_filing = tax_filing
    end

    def filing_data
      return @filing_data if @filing_data
      unless tax_filing.april_model_id
        tax_filing.update(april_model_id: 'FILING')
      end

      response = get_filing_data
      if response.status == 403 || response.status == 443
        Rails.cache.delete("april-jwt-#{tax_filing.user.email}")
        response = get_filing_data
      end

      @filing_data = response.status == 200 ? response.data.responseJson : nil
    end

    def get_filing_data
      Vault::Client.new.april_data_model_api.post(
        user: tax_filing.user,
        data_model_id: tax_filing.april_model_id,
        data: {
          application_name: 'FILING'
        }
      )
    end

    def data_model_list
      @data_model_list ||=
        Vault::Client.new.april_partner_adapter.get(
          resource: '/v2/outgoing/list'
        )
    end

    # unneeded - but this could be helpful if they have more data models
    # we care about
    # def filing_model_id
    #   return @filing_model_id if @filing_model_id

    #   return tax_filing.april_model_id if tax_filing.april_model_id

    #   data_model_id = ''

    #   unless data_model_list.data && data_model_list.data.apis
    #     return nil
    #   end
    #   data_model_list
    #     .data
    #     .apis
    #     .each do |data_model|
    #       if data_model['name'] == 'FILING_DATA_OUT'
    #         data_model_id = data_model['dataModelId']
    #       end
    #     end

    #   tax_filing.update(april_model_id: data_model_id) if data_model_id
    #   @filing_model_id = data_model_id
    # end
  end
end
