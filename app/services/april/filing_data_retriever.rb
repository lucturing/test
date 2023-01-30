module April
  class FilingDataRetriever
    attr_reader :email

    def initialize(email:)
      @email = email
    end

    def filing_data
      return @filing_data if @filing_data
      return nil unless data_model_upstream_id

      response =
        Vault::Client.new.april_data_model_api.post(
          email: email,
          data_model_id: data_model_upstream_id
        )

      @filing_data = response.status == 200 ? response.data.responseJson : nil
    end

    def data_model_upstream_id
      return @data_model_upstream_id if @data_model_upstream_id

      data_model_id = ''
      response = Vault::Client.new.april_list_api.get(email: email)
      return nil unless response.data && response.data.apis
      response
        .data
        .apis
        .each do |data_model|
          if data_model['name'] == 'FILING_DATA_OUT'
            data_model_id = data_model['dataModelId']
          end
        end
      @data_model_upstream_id = data_model_id
    end
  end
end
